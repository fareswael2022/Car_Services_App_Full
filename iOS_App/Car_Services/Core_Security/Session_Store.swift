import Foundation
import Observation

/// What the app knows about this device: its station binding, the signed-in user, the language.
struct Session: Equatable, Sendable {
    var stationCode: String? = nil
    var stationName: String? = nil
    var deviceId: String? = nil
    var accessToken: String? = nil
    var refreshToken: String? = nil
    var language: String = "en"
    var displayName: String? = nil
    var permissions: Set<String> = []

    var isBound: Bool { stationCode != nil && deviceId != nil }
    var isSignedIn: Bool { isBound && accessToken != nil }
}

/// Device binding + tokens. Mirrors Android `SessionStore`.
@MainActor
@Observable
final class SessionStore {
    private enum Keys {
        static let prefix = "car_services_session."
        static let stationCode = prefix + "station_code"
        static let stationName = prefix + "station_name"
        static let deviceId = prefix + "device_id"
        static let language = prefix + "language"
        static let displayName = prefix + "display_name"
        static let permissions = prefix + "permissions"
        static let access = "access_token"
        static let refresh = "refresh_token"
    }

    private let defaults: UserDefaults
    private(set) var session: Session
    var onSessionChanged: ((Session) -> Void)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let perms = (defaults.string(forKey: Keys.permissions) ?? "")
            .split(separator: ",").map(String.init).filter { !$0.isEmpty }
        self.session = Session(
            stationCode: defaults.string(forKey: Keys.stationCode),
            stationName: defaults.string(forKey: Keys.stationName),
            deviceId: defaults.string(forKey: Keys.deviceId),
            accessToken: KeychainStore.read(account: Keys.access),
            refreshToken: KeychainStore.read(account: Keys.refresh),
            language: defaults.string(forKey: Keys.language) ?? "en",
            displayName: defaults.string(forKey: Keys.displayName),
            permissions: Set(perms)
        )
    }

    func saveBinding(stationCode: String, stationName: String, deviceId: String) {
        defaults.set(stationCode, forKey: Keys.stationCode)
        defaults.set(stationName, forKey: Keys.stationName)
        defaults.set(deviceId, forKey: Keys.deviceId)
        session.stationCode = stationCode
        session.stationName = stationName
        session.deviceId = deviceId
        onSessionChanged?(session)
    }

    func saveTokens(accessToken: String, refreshToken: String, displayName: String? = nil) {
        KeychainStore.save(accessToken, account: Keys.access)
        KeychainStore.save(refreshToken, account: Keys.refresh)
        if let displayName {
            defaults.set(displayName, forKey: Keys.displayName)
            session.displayName = displayName
        }
        session.accessToken = accessToken
        session.refreshToken = refreshToken
        onSessionChanged?(session)
    }

    func savePermissions(_ permissions: [String]) {
        let sorted = permissions.sorted()
        defaults.set(sorted.joined(separator: ","), forKey: Keys.permissions)
        session.permissions = Set(sorted)
        onSessionChanged?(session)
    }

    func setLanguage(_ code: String) {
        defaults.set(code, forKey: Keys.language)
        session.language = code
        onSessionChanged?(session)
    }

    /// Logout: tokens go, the station binding stays.
    func signOut() {
        KeychainStore.delete(account: Keys.access)
        KeychainStore.delete(account: Keys.refresh)
        defaults.removeObject(forKey: Keys.displayName)
        defaults.removeObject(forKey: Keys.permissions)
        session.accessToken = nil
        session.refreshToken = nil
        session.displayName = nil
        session.permissions = []
        onSessionChanged?(session)
    }

    /// "Change station": wipe this tenant's data from the phone completely.
    func unbind() {
        let lang = session.language
        KeychainStore.deleteAll()
        defaults.removeObject(forKey: Keys.stationCode)
        defaults.removeObject(forKey: Keys.stationName)
        defaults.removeObject(forKey: Keys.deviceId)
        defaults.removeObject(forKey: Keys.displayName)
        defaults.removeObject(forKey: Keys.permissions)
        session = Session(language: lang)
        onSessionChanged?(session)
    }
}

/// Thread-safe bridge between `SessionStore` (@MainActor) and `ApiClient` (background threads).
final class SessionTokenProvider: TokenProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var _accessToken: String?
    private var _refreshToken: String?
    private var _language: String = "en"
    private weak var store: SessionStore?

    @MainActor
    init(store: SessionStore) {
        self.store = store
        self.sync(from: store.session)
        store.onSessionChanged = { [weak self] s in self?.sync(from: s) }
    }

    func sync(from session: Session) {
        lock.lock()
        _accessToken = session.accessToken
        _refreshToken = session.refreshToken
        _language = session.language
        lock.unlock()
    }

    func accessToken() -> String? { lock.lock(); defer { lock.unlock() }; return _accessToken }
    func refreshToken() -> String? { lock.lock(); defer { lock.unlock() }; return _refreshToken }
    func language() -> String { lock.lock(); defer { lock.unlock() }; return _language }

    func onTokensRefreshed(accessToken: String, refreshToken: String) {
        lock.lock()
        _accessToken = accessToken
        _refreshToken = refreshToken
        lock.unlock()
        Task { @MainActor [weak self] in
            self?.store?.saveTokens(accessToken: accessToken, refreshToken: refreshToken)
        }
    }

    func onSessionExpired() {
        lock.lock()
        _accessToken = nil
        _refreshToken = nil
        lock.unlock()
        Task { @MainActor [weak self] in
            self?.store?.signOut()
        }
    }
}
