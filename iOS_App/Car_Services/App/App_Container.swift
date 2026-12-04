import Foundation
import Observation

/// Manual dependency container (mirrors Android `AppContainer`).
@MainActor
@Observable
final class AppContainer {
    nonisolated static let defaultBaseURL = URL(string: ProcessInfo.processInfo.environment["API_BASE_URL"] ?? "http://127.0.0.1:3000/v1/")!

    let sessions: SessionStore
    let tokenProvider: SessionTokenProvider
    let apiClient: ApiClient
    let api: CarServicesApi
    let authRepository: AuthRepository
    let stationRepository: StationRepository

    init(baseURL: URL = AppContainer.defaultBaseURL) {
        let sessions = SessionStore()
        let tokenProvider = SessionTokenProvider(store: sessions)
        let client = ApiClient(baseURL: baseURL, tokens: tokenProvider, appVersion: "0.1.0", debug: true)
        let api = CarServicesApi(client: client)

        self.sessions = sessions
        self.tokenProvider = tokenProvider
        self.apiClient = client
        self.api = api
        self.authRepository = AuthRepository(api: api, sessions: sessions, appVersion: "0.1.0")
        self.stationRepository = StationRepository(api: api)

        LanguageState.shared.language = AppLanguage.fromCode(sessions.session.language)
    }
}
