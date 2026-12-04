import Foundation

/// Where sign-in stands after a step (mirrors Android `SignInStep`).
enum SignInStep: Sendable {
    case signedIn(MeResponse)
    case needsCode(mfaToken: String, user: MeResponse)
    case needsSetup(setup: SetupNeeds, user: MeResponse)
}

/// Repository layer: talks to the API and keeps the device session in sync.
@MainActor
final class AuthRepository {
    private let api: CarServicesApi
    private let sessions: SessionStore
    private let appVersion: String

    private var setupToken: String? = nil
    private var setupUser: MeResponse? = nil
    private(set) var setupNeeds: SetupNeeds? = nil
    var pendingUser: MeResponse? { setupUser }

    init(api: CarServicesApi, sessions: SessionStore, appVersion: String) {
        self.api = api
        self.sessions = sessions
        self.appVersion = appVersion
    }

    func bindDevice(stationCode: String) async -> ApiResult<Void> {
        let code = stationCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let result = await apiCall {
            try await self.api.bind(BindRequest(
                stationCode: code,
                platform: "ios",
                model: "iPhone",
                osVersion: ProcessInfo.processInfo.operatingSystemVersionString,
                appVersion: self.appVersion
            ))
        }
        if case .success(let resp) = result {
            sessions.saveBinding(stationCode: resp.stationCode, stationName: resp.stationName, deviceId: resp.deviceId)
            return .success(())
        }
        switch result {
        case .failure(let p): return .failure(p)
        case .networkError: return .networkError
        case .success: return .success(())
        }
    }

    func login(username: String, password: String) async -> ApiResult<SignInStep> {
        let session = sessions.session
        guard let stationCode = session.stationCode, let deviceId = session.deviceId else {
            return .failure(Problem(code: "DEVICE_NOT_BOUND"))
        }
        let result = await apiCall {
            try await self.api.login(LoginRequest(stationCode: stationCode, deviceId: deviceId, username: username.trimmingCharacters(in: .whitespacesAndNewlines), password: password))
        }
        return handleResult(result)
    }

    func verifyCode(mfaToken: String, code: String) async -> ApiResult<SignInStep> {
        let result = await apiCall {
            try await self.api.verifyMfa(MfaVerifyRequest(mfaToken: mfaToken, code: code.trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        return handleResult(result)
    }

    func changePassword(current: String, new: String) async -> ApiResult<SetupNeeds?> {
        guard let token = setupToken else { return .failure(Problem(code: "SETUP_EXPIRED")) }
        let result = await apiCall {
            try await self.api.changePassword(bearer: "Bearer \(token)", PasswordChangeRequest(currentPassword: current, newPassword: new))
        }
        switch result {
        case .success(let resp): return applySession(resp)
        case .failure(let p): return .failure(p)
        case .networkError: return .networkError
        }
    }

    func startTwoStep() async -> ApiResult<MfaSetupResponse> {
        guard let token = setupToken else { return .failure(Problem(code: "SETUP_EXPIRED")) }
        return await apiCall { try await self.api.startMfaSetup(bearer: "Bearer \(token)") }
    }

    func enableTwoStep(code: String) async -> ApiResult<[String]> {
        guard let token = setupToken else { return .failure(Problem(code: "SETUP_EXPIRED")) }
        let result = await apiCall {
            try await self.api.enableMfa(bearer: "Bearer \(token)", MfaEnableRequest(code: code.trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        switch result {
        case .success(let resp):
            switch applySession(resp) {
            case .success: return .success(resp.recoveryCodes)
            case .failure(let p): return .failure(p)
            case .networkError: return .networkError
            }
        case .failure(let p): return .failure(p)
        case .networkError: return .networkError
        }
    }

    func logout() async {
        _ = await apiCall { try await self.api.logout() }
        sessions.signOut()
    }

    func cancelSetup() { setupToken = nil; setupUser = nil; setupNeeds = nil }
    func changeStation() { sessions.unbind() }
    func setLanguage(_ code: String) {
        sessions.setLanguage(code)
        LanguageState.shared.language = AppLanguage.fromCode(code)
    }

    private func handleResult(_ result: ApiResult<LoginResponse>) -> ApiResult<SignInStep> {
        switch result {
        case .failure(let p): return .failure(p)
        case .networkError: return .networkError
        case .success(let resp):
            if resp.mfaRequired, let mfaToken = resp.mfaToken {
                return .success(.needsCode(mfaToken: mfaToken, user: resp.user))
            }
            if let setup = resp.setup, let access = resp.accessToken {
                setupToken = access; setupUser = resp.user; setupNeeds = setup
                return .success(.needsSetup(setup: setup, user: resp.user))
            }
            if let access = resp.accessToken, let refresh = resp.refreshToken {
                sessions.saveTokens(accessToken: access, refreshToken: refresh, displayName: resp.user.displayName)
                sessions.savePermissions(resp.user.permissions)
                cancelSetup()
                return .success(.signedIn(resp.user))
            }
            return .failure(Problem(code: "UNEXPECTED_RESPONSE"))
        }
    }

    private func applySession(_ resp: SessionResponse) -> ApiResult<SetupNeeds?> {
        if resp.setup == nil, let refresh = resp.refreshToken {
            sessions.saveTokens(accessToken: resp.accessToken, refreshToken: refresh, displayName: setupUser?.displayName)
            if let perms = setupUser?.permissions { sessions.savePermissions(perms) }
            cancelSetup()
            return .success(nil)
        } else {
            setupToken = resp.accessToken
            setupNeeds = resp.setup
            return .success(resp.setup)
        }
    }
}
