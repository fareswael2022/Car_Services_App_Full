import Foundation
import Observation

/// 02 - Worker home session loader (mirrors Android `HomeViewModel`).
@MainActor
@Observable
final class HomeViewModel {
    private let api: CarServicesApi
    private let sessions: SessionStore

    var loading: Bool = true
    var me: MeResponse? = nil

    init(api: CarServicesApi, sessions: SessionStore) {
        self.api = api
        self.sessions = sessions
        refresh()
    }

    func refresh() {
        loading = true
        Task {
            if case .success(let user) = await apiCall({ try await self.api.me() }) {
                sessions.savePermissions(user.permissions)
                me = user
            }
            loading = false
        }
    }

    func signOut(onDone: @escaping () -> Void) {
        Task {
            _ = await apiCall { try await self.api.logout() }
            sessions.signOut()
            onDone()
        }
    }
}
