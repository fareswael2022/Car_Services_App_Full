import SwiftUI

/* ============================================================================ Station shell */

struct StationApp: View {
    let repository: StationRepository
    let userName: String
    let stationName: String
    let permissions: Set<String>
    var loading: Bool = false
    var onRetry: () -> Void = {}
    let onSignOut: () -> Void

    var body: some View {
        if permissions.isEmpty {
            AccessLoadingView(loading: loading, onRetry: onRetry, onSignOut: onSignOut)
        } else {
            StationShell(repository: repository, userName: userName, stationName: stationName, access: Access(permissions: permissions), onSignOut: onSignOut)
        }
    }
}

private struct StationShell: View {
    let repository: StationRepository
    let userName: String
    let stationName: String
    let access: Access
    let onSignOut: () -> Void

    @State private var nav = StationNav()
    @State private var tab = 0

    private var tabs: [HomeTab] {
        var list: [HomeTab] = [.home]
        if access.can("orders.view") { list.append(.orders) }
        if access.can("customers.view") { list.append(.cars) }
        list.append(.more)
        return list
    }

    var body: some View {
        let top = nav.stack.last
        ZStack(alignment: .bottom) {
            Group {
                if let screen = top {
                    if access.can(screen) {
                        ScreenHost(screen: screen, nav: nav, userName: userName, repo: repository)
                    } else {
                        NoAccessScreen(nav: nav)
                    }
                } else {
                    switch tabs.indices.contains(tab) ? tabs[tab] : .more {
                    case .home:
                        switch access.home {
                        case .dashboard:
                            DashboardScreen(nav: nav, userName: userName, stationName: stationName, isRoot: true, repo: repository)
                        case .finance:
                            FinanceScreen(nav: nav, repo: repository, isRoot: true)
                        default:
                            WorkerHomeScreen(nav: nav, userName: userName, stationName: stationName, repo: repository)
                        }
                    case .orders:
                        OrdersScreen(nav: nav, repo: repository)
                    case .cars:
                        CustomersScreen(nav: nav, repo: repository)
                    case .more:
                        MoreScreen(nav: nav, userName: userName, stationName: stationName, access: access) {
                            Task {
                                _ = await OfflineQueue.shared.flush(repo: repository)
                                OfflineQueue.shared.clear()
                                onSignOut()
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if top == nil {
                FloatingNavBar(
                    items: tabs.map { NavItem(label: l($0.en, $0.ar), icon: $0.icon) },
                    selected: tab,
                    onSelect: { tab = $0 },
                    onCenter: access.can(.scan) ? { nav.open(.scan) } : nil,
                    centerLabel: l("Scan", "مسح")
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .task {
            while !Task.isCancelled {
                if OfflineQueue.shared.items.contains(where: { $0.failed == nil }) {
                    _ = await OfflineQueue.shared.flush(repo: repository)
                }
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }
}

private struct ScreenHost: View {
    let screen: StationScreen
    let nav: StationNav
    let userName: String
    let repo: StationRepository

    var body: some View {
        switch screen {
        case .s2: PasswordScreen(nav: nav)
        case .w7: MyProfileScreen(nav: nav, userName: userName, repo: repo)
        case .checkIn: CheckInScreen(nav: nav, repo: repo)
        case .checkInOk: CheckInResultScreen(nav: nav, ok: true)
        case .checkInRefused: CheckInResultScreen(nav: nav, ok: false)
        case .checkOut: CheckOutScreen(nav: nav, repo: repo)
        case .scan: ScanPlateScreen(nav: nav, repo: repo)
        case .newCar: NewCarScreen(nav: nav, repo: repo)
        case .returning: ReturningCarScreen(nav: nav, repo: repo)
        case .history: HistoryScreen(nav: nav, repo: repo)
        case .repairs: NewOrderScreen(nav: nav, repo: repo)
        case .inProgress: OrderScreen(nav: nav, repo: repo)
        case .checkout: CheckoutScreen(nav: nav, repo: repo)
        case .payment: PaymentScreen(nav: nav, repo: repo)
        case .paid: PaidScreen(nav: nav, repo: repo)
        case .customer: CustomerProfileScreen(nav: nav, repo: repo)
        case .dashboard: DashboardScreen(nav: nav, userName: userName, stationName: "", isRoot: false, repo: repo)
        case .attendance: AttendanceBoardScreen(nav: nav, repo: repo)
        case .performance: PerformanceScreen(nav: nav, repo: repo)
        case .finance: FinanceScreen(nav: nav, repo: repo)
        case .payments: PaymentsScreen(nav: nav, repo: repo)
        case .drawer: CashDrawerScreen(nav: nav, repo: repo)
        case .w1: WorkersScreen(nav: nav, repo: repo)
        case .w2: AddWorkerScreen(nav: nav, repo: repo)
        case .w3: WorkerProfileScreen(nav: nav, repo: repo)
        case .w4: FaceEnrollScreen(nav: nav, repo: repo)
        case .w5: AccountSecurityScreen(nav: nav, repo: repo)
        case .w6: DeactivateScreen(nav: nav, repo: repo)
        case .s3: SetupWizardScreen(nav: nav, repo: repo)
        case .s4: BranchesScreen(nav: nav, repo: repo)
        case .acc19: WorkerAccountScreen(nav: nav, repo: repo)
        case .services: ServicesScreen(nav: nav, repo: repo)
        case .tax: TaxPermissionsScreen(nav: nav, repo: repo)
        case .roles: RolesScreen(nav: nav, repo: repo)
        case .excel: ExcelScreen(nav: nav, repo: repo)
        case .activity: ActivityScreen(nav: nav, repo: repo)
        case .notifications: NotificationsScreen(nav: nav, repo: repo)
        case .settings: SettingsScreen(nav: nav, repo: repo)
        case .plan: PlanScreen(nav: nav, repo: repo)
        case .ai: AiScreen(nav: nav, repo: repo)
        case .support: SupportScreen(nav: nav, repo: repo)
        case .offline: OfflineScreen(nav: nav, repo: repo)
        }
    }
}

private struct AccessLoadingView: View {
    let loading: Bool
    let onRetry: () -> Void
    let onSignOut: () -> Void

    var body: some View {
        CarPage(title: l("Your station", "محطتك")) {
            GlassCard(spacing: 12) {
                if loading {
                    CarLinearProgress()
                    Text(l("Loading your access…", "جارٍ تحميل صلاحياتك…")).carStyle(.bodyMedium, color: CarColors.textSecondary)
                } else {
                    Text(l("Couldn't reach the station. Check the connection and try again.", "تعذر الاتصال بالمحطة. تحقق من الاتصال وحاول مرة أخرى."))
                        .carStyle(.bodyMedium, color: CarColors.navyInk)
                    CarButton(l("Try again", "حاول مرة أخرى"), action: onRetry)
                    CarButton(l("Sign out", "تسجيل الخروج"), tone: CarColors.orange, action: onSignOut)
                }
            }
        }
    }
}

private struct NoAccessScreen: View {
    let nav: StationNav
    var body: some View {
        CarPage(title: l("Not available", "غير متاح"), onBack: nav.back) {
            GlassCard {
                Text(l("Your role doesn't include this. Ask the station owner if you need it.", "دورك لا يشمل هذه الصفحة. اطلبها من مالك المحطة إذا احتجتها."))
                    .carStyle(.bodyMedium, color: CarColors.navyInk)
            }
        }
    }
}
