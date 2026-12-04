import Foundation
import Observation

@MainActor
@Observable
final class BindViewModel {
    private let repository: AuthRepository
    var stationCode: String = ""
    var loading: Bool = false
    var errorCode: String? = nil
    var bound: Bool = false

    init(repository: AuthRepository) { self.repository = repository }

    func onCodeChange(_ value: String) {
        stationCode = String(value.prefix(12))
        errorCode = nil
    }

    func bind() {
        let code = stationCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if code.count < 4 { errorCode = "VALIDATION_FAILED"; return }
        loading = true; errorCode = nil
        Task {
            switch await repository.bindDevice(stationCode: code) {
            case .success: loading = false; bound = true
            case .failure(let p): loading = false; errorCode = p.code
            case .networkError: loading = false; errorCode = "NETWORK"
            }
        }
    }

    func setLanguage(_ code: String) { repository.setLanguage(code) }
}

@MainActor
@Observable
final class LoginViewModel {
    private let repository: AuthRepository
    var username: String = ""
    var password: String = ""
    var code: String = ""
    var mfaToken: String? = nil
    var loading: Bool = false
    var errorCode: String? = nil
    var signedIn: Bool = false
    var needsSetup: Bool = false

    init(repository: AuthRepository) { self.repository = repository }

    func onCodeChange(_ value: String) {
        let filtered = value.uppercased().filter { $0.isLetter || $0.isNumber || $0 == "-" }
        code = String(filtered.prefix(9))
        errorCode = nil
    }

    func signIn() {
        if username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty {
            errorCode = "VALIDATION_FAILED"; return
        }
        runStep { await self.repository.login(username: self.username, password: self.password) }
    }

    func verifyCode() {
        guard let token = mfaToken else { return }
        if code.count < 6 { errorCode = "VALIDATION_FAILED"; return }
        runStep { await self.repository.verifyCode(mfaToken: token, code: self.code) }
    }

    func cancelCode() { mfaToken = nil; code = ""; errorCode = nil; password = "" }
    func setupHandled() { needsSetup = false }
    func changeStation() { repository.changeStation() }
    func setLanguage(_ code: String) { repository.setLanguage(code) }

    private func runStep(_ call: @escaping () async -> ApiResult<SignInStep>) {
        loading = true; errorCode = nil
        Task {
            switch await call() {
            case .success(let step):
                loading = false
                switch step {
                case .signedIn:
                    signedIn = true; password = ""; code = ""; mfaToken = nil
                case .needsCode(let token, _):
                    mfaToken = token; code = ""
                case .needsSetup:
                    needsSetup = true; password = ""; code = ""; mfaToken = nil
                }
            case .failure(let p):
                loading = false
                if p.code == "MFA_EXPIRED" {
                    errorCode = "MFA_EXPIRED"; mfaToken = nil; code = ""; password = ""
                } else {
                    errorCode = p.code
                    if mfaToken != nil { code = "" }
                }
            case .networkError:
                loading = false; errorCode = "NETWORK"
            }
        }
    }
}

enum SetupStep: Hashable { case password, twoStepIntro, twoStepCode, recoveryCodes, done }

@MainActor
@Observable
final class SetupViewModel {
    private let repository: AuthRepository
    var step: SetupStep
    var currentPassword: String = ""
    var newPassword: String = ""
    var confirmPassword: String = ""
    var secret: String? = nil
    var otpauthUri: String? = nil
    var code: String = ""
    var recoveryCodes: [String] = []
    var savedCodes: Bool = false
    var loading: Bool = false
    var errorCode: String? = nil

    let username: String
    let displayName: String
    let minLength: Int
    let needsTwoStep: Bool
    let hadPasswordStep: Bool
    let expired: Bool

    init(repository: AuthRepository) {
        self.repository = repository
        let needs = repository.setupNeeds
        self.step = needs?.password == true ? .password : .twoStepIntro
        self.username = repository.pendingUser?.username ?? ""
        self.displayName = repository.pendingUser?.displayName ?? ""
        let privileged = repository.pendingUser?.roles.contains(where: { $0 == "owner" || $0 == "accountant" }) == true
        self.minLength = privileged ? 10 : 8
        self.needsTwoStep = needs?.mfa == true
        self.hadPasswordStep = needs?.password == true
        self.expired = needs == nil
    }

    func onCode(_ value: String) {
        code = String(value.filter(\.isNumber).prefix(6))
        errorCode = nil
    }

    func savePassword() {
        if newPassword != confirmPassword { errorCode = "PASSWORD_MISMATCH"; return }
        loading = true; errorCode = nil
        Task {
            switch await repository.changePassword(current: currentPassword, new: newPassword) {
            case .success(let remaining):
                loading = false; currentPassword = ""; newPassword = ""; confirmPassword = ""
                step = remaining?.mfa == true ? .twoStepIntro : .done
            case .failure(let p): loading = false; errorCode = p.code
            case .networkError: loading = false; errorCode = "NETWORK"
            }
        }
    }

    func startTwoStep() {
        loading = true; errorCode = nil
        Task {
            switch await repository.startTwoStep() {
            case .success(let resp):
                loading = false; secret = resp.secret; otpauthUri = resp.otpauthUri; step = .twoStepCode
            case .failure(let p): loading = false; errorCode = p.code
            case .networkError: loading = false; errorCode = "NETWORK"
            }
        }
    }

    func enableTwoStep() {
        if code.count != 6 { errorCode = "VALIDATION_FAILED"; return }
        loading = true; errorCode = nil
        Task {
            switch await repository.enableTwoStep(code: code) {
            case .success(let codes):
                loading = false; recoveryCodes = codes; code = ""; step = .recoveryCodes
            case .failure(let p): loading = false; errorCode = p.code; code = ""
            case .networkError: loading = false; errorCode = "NETWORK"
            }
        }
    }

    func finish() { step = .done; recoveryCodes = [] }
    func cancel() { repository.cancelSetup() }
}

func authErrorText(_ code: String?, arabic: Bool) -> String? {
    guard let code else { return nil }
    switch code {
    case "NETWORK": return arabic ? "تعذّر الوصول إلى الخادم. تحقق من الشبكة وتشغيل الخادم." : "Cannot reach the server. Check Wi-Fi and that the backend is running."
    case "STATION_NOT_FOUND": return arabic ? "كود المحطة غير صحيح." : "Station code not found."
    case "STATION_SUSPENDED": return arabic ? "هذه المحطة موقوفة." : "This station is suspended."
    case "INVALID_CREDENTIALS": return arabic ? "اسم المستخدم أو كلمة المرور غير صحيحة." : "Username or password is incorrect."
    case "ACCOUNT_LOCKED": return arabic ? "محاولات كثيرة. حاول بعد 15 دقيقة." : "Too many attempts. Try again in 15 minutes."
    case "DEVICE_NOT_BOUND": return arabic ? "هذا الهاتف غير مربوط بالمحطة." : "This phone is not bound to the station."
    case "VALIDATION_FAILED": return arabic ? "أكمل الحقول المطلوبة." : "Please fill in the required fields."
    case "MFA_INVALID": return arabic ? "الرمز غير صحيح. استخدم الرمز الحالي من تطبيق المصادقة." : "That code is not correct. Use the current code from your authenticator app."
    case "MFA_EXPIRED", "SETUP_EXPIRED", "TOKEN_STALE": return arabic ? "انتهت المهلة. سجّل الدخول مرة أخرى." : "This step timed out. Please sign in again."
    case "PASSWORD_POLICY": return arabic ? "كلمة المرور لا تطابق الشروط بالأسفل." : "The new password does not meet the rules below."
    case "PASSWORD_MISMATCH": return arabic ? "كلمتا المرور غير متطابقتين." : "The two passwords do not match."
    case "SIGNED_OUT": return arabic ? "تم تسجيل خروجك من هذا الهاتف." : "You were signed out on this phone."
    default: return arabic ? "حدث خطأ (\(code))." : "Something went wrong (\(code))."
    }
}
