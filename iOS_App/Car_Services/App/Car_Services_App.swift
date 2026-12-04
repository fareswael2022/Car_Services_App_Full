import SwiftUI

enum AppRoute: Hashable { case bind, login, setup, home }

@main
struct CarServicesApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            CarTheme {
                AppNavHost(container: container)
            }
        }
    }
}

/// Bind -> Login -> Setup (S2) -> Home (02+). Start route follows the stored session.
struct AppNavHost: View {
    let container: AppContainer
    @State private var route: AppRoute = .bind
    @State private var initialized = false

    var body: some View {
        let session = container.sessions.session
        Group {
            switch route {
            case .bind:
                BindScreen(viewModel: BindViewModel(repository: container.authRepository)) {
                    route = .login
                }
            case .login:
                LoginScreen(
                    viewModel: LoginViewModel(repository: container.authRepository),
                    stationName: session.stationName ?? "",
                    onSignedIn: { route = .home },
                    onStationChanged: { route = .bind },
                    onNeedsSetup: { route = .setup }
                )
            case .setup:
                AccountSetupScreen(
                    viewModel: SetupViewModel(repository: container.authRepository),
                    onDone: { route = .home },
                    onCancel: { route = .login }
                )
            case .home:
                HomeRootView(container: container) {
                    route = .login
                }
            }
        }
        .onAppear {
            guard !initialized else { return }
            initialized = true
            if session.isSignedIn { route = .home }
            else if session.isBound { route = .login }
            else { route = .bind }
        }
        .onChange(of: session.isSignedIn) { _, signedIn in
            if route == .home && !signedIn {
                route = session.isBound ? .login : .bind
            }
        }
    }
}

private struct HomeRootView: View {
    let container: AppContainer
    let onSignedOut: () -> Void
    @State private var vm: HomeViewModel

    init(container: AppContainer, onSignedOut: @escaping () -> Void) {
        self.container = container
        self.onSignedOut = onSignedOut
        _vm = State(initialValue: HomeViewModel(api: container.api, sessions: container.sessions))
    }

    var body: some View {
        let session = container.sessions.session
        let perms = vm.me.map { Set($0.permissions) } ?? session.permissions
        StationApp(
            repository: container.stationRepository,
            userName: vm.me?.displayName ?? session.displayName ?? "",
            stationName: vm.me?.stationName ?? session.stationName ?? "",
            permissions: perms,
            loading: vm.loading && vm.me == nil && session.permissions.isEmpty,
            onRetry: { vm.refresh() },
            onSignOut: { vm.signOut(onDone: onSignedOut) }
        )
    }
}
