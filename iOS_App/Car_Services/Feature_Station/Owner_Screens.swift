import SwiftUI

/* ===================================================================== 16 owner dashboard */

struct DashboardScreen: View {
    let nav: StationNav
    let userName: String
    let stationName: String
    var isRoot: Bool = false
    let repo: StationRepository

    @State private var rangeIdx = 1 // 0=today, 1=7d, 2=30d
    @State private var data: OwnerDashboard? = nil
    @State private var loading = true

    private let ranges = ["today", "7d", "30d"]

    var body: some View {
        CarPage(
            title: isRoot ? (stationName.isEmpty ? l("Owner dashboard", "لوحة المالك") : stationName) : l("Owner dashboard", "لوحة المالك"),
            subtitle: isRoot ? userName : "16",
            onBack: isRoot ? nil : { nav.back() },
            actions: {
                GlassIconButton(icon: "bell", description: l("Notifications", "الإشعارات"), badge: true) {
                    nav.open(.notifications)
                }
            }
        ) {
            SegmentedTabs(options: [l("Today", "اليوم"), l("7 days", "٧ أيام"), l("30 days", "٣٠ يوماً")], selected: rangeIdx) { i in
                rangeIdx = i
                Task { await load() }
            }

            if loading && data == nil { GlassCard { CarLinearProgress() } }
            if let d = data {
                NavyCard {
                    HStack {
                        Text(l("Revenue", "الإيرادات")).carStyle(.labelMedium, color: CarColors.tealGlow)
                        Spacer()
                        if let pct = d.changePct {
                            StatusPill(text: String(format: "%+.1f%%", pct), color: pct >= 0 ? CarColors.tealGlow : CarColors.orange)
                        }
                    }
                    Spacer().frame(height: 6)
                    BigNumber(text: money(d.revenueFils), color: .white, size: 32)
                    Spacer().frame(height: 4)
                    Text("\(d.receipts) \(l("receipts · avg", "إيصال · متوسط")) \(money(d.averageTicketFils))")
                        .carStyle(.bodyMedium, color: CarColors.onNavyMuted)
                }

                HStack(spacing: 12) {
                    StatTile(value: "\(d.orders.open + d.orders.working + d.orders.ready)", label: l("Live orders", "طلبات حية"), icon: "timer")
                    StatTile(value: "\(d.attendance.present)/\(d.attendance.team)", label: l("Team in", "الحضور"), icon: "person.3", accent: CarColors.navy)
                }

                if !d.trend.isEmpty {
                    GlassCard(spacing: 10) {
                        Text(l("Revenue trend", "اتجاه الإيرادات")).carStyle(.titleMedium, color: CarColors.navy)
                        BarChart(values: d.trend.map { Double($0.revenueFils) / 1000.0 },
                                 labels: d.trend.map { String($0.day.suffix(2)) })
                    }
                }

                if !d.topServices.isEmpty {
                    SectionTitle(text: l("Top services", "أكثر الخدمات طلباً"))
                    GlassCard(padding: 8) {
                        ForEach(d.topServices) { s in
                            CarRow(isArabic ? (s.nameAr ?? s.nameEn) : s.nameEn, subtitle: "\(s.qty) ×", icon: "wrench.and.screwdriver") {
                                Text(money(s.revenueFils)).carStyle(.titleMedium, color: CarColors.navy)
                            }
                        }
                    }
                }

                SectionTitle(text: l("Quick links", "روابط سريعة"))
                GlassCard(padding: 8) {
                    CarRow(l("Attendance board", "لوحة الحضور"), subtitle: "17", icon: "person.3") { nav.open(.attendance) }
                    CarRow(l("Employee performance", "أداء الموظفين"), subtitle: "18", icon: "chart.bar") { nav.open(.performance) }
                    CarRow(l("Finance", "المالية"), subtitle: "23", icon: "wallet.pass") { nav.open(.finance) }
                    CarRow(l("Cash drawer close", "إغلاق الخزينة"), subtitle: "S11", icon: "tray.full") { nav.open(.drawer) }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        if case .success(let d) = await repo.call({ try await $0.ownerDashboard(range: ranges[rangeIdx]) }) { data = d }
        loading = false
    }
}

/* =================================================================== 17 attendance board */

struct AttendanceBoardScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var board: AttendanceBoard? = nil
    @State private var loading = true

    var body: some View {
        CarPage(title: l("Attendance board", "لوحة الحضور"), subtitle: board?.date ?? "17", onBack: nav.back) {
            if loading && board == nil { GlassCard { CarLinearProgress() } }
            if let b = board {
                HStack(spacing: 12) {
                    StatTile(value: "\(b.totals.in)", label: l("In", "حاضر"), icon: "checkmark.circle", accent: CarColors.teal)
                    StatTile(value: "\(b.totals.late)", label: l("Late", "متأخر"), icon: "clock", accent: CarColors.amber)
                    StatTile(value: "\(b.totals.absent)", label: l("Absent", "غائب"), icon: "nosign", accent: CarColors.orange)
                }
                GlassCard(padding: 8) {
                    ForEach(b.workers) { w in
                        CarRow(w.name, subtitle: "\(w.employeeCode ?? "") · \(formatMinutes(w.minutesWorked))", avatar: w.name) {
                            StatusPill(text: w.state.replacingOccurrences(of: "_", with: " "),
                                       color: w.state == "in" ? CarColors.teal : (w.state == "in_late" ? CarColors.amber : CarColors.orange))
                        }
                    }
                }
            }
        }
        .task {
            loading = true
            if case .success(let b) = await repo.call({ try await $0.attendanceBoard() }) { board = b }
            loading = false
        }
    }
}

/* ====================================================================== 18 performance */

struct PerformanceScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var report: PerformanceReport? = nil

    var body: some View {
        CarPage(title: l("Employee performance", "أداء الموظفين"), subtitle: "18", onBack: nav.back) {
            if let r = report {
                ForEach(r.workers) { w in
                    GlassCard(spacing: 6) {
                        HStack {
                            Avatar(name: w.name, size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(w.name).carStyle(.titleMedium, color: CarColors.navy)
                                Text(l("\(w.servicesDone) services · \(w.ordersTouched) orders", "\(w.servicesDone) خدمة · \(w.ordersTouched) طلب"))
                                    .carStyle(.bodyMedium, color: CarColors.textSecondary)
                            }
                            Spacer()
                            Text(money(w.serviceRevenueFils)).carStyle(.titleMedium, color: CarColors.teal)
                        }
                        HairDivider()
                        KeyValue(label: l("Days present / late", "أيام الحضور / التأخير"), value: "\(w.daysPresent) / \(w.lateDays)")
                        KeyValue(label: l("Avg service time", "متوسط وقت الخدمة"), value: w.averageServiceMinutes.map { "\($0) min" } ?? "—")
                    }
                }
            } else {
                GlassCard { CarLinearProgress() }
            }
        }
        .task {
            let today = isoToday()
            if case .success(let r) = await repo.call({ try await $0.performance(from: isoDaysAgo(30), to: today) }) { report = r }
        }
    }
}

/* ========================================================================== 23 finance */

struct FinanceScreen: View {
    let nav: StationNav
    let repo: StationRepository
    var isRoot: Bool = false
    @State private var data: FinanceDashboard? = nil

    var body: some View {
        CarPage(title: l("Finance", "المالية"), subtitle: isRoot ? l("Station finance", "مالية المحطة") : "23", onBack: isRoot ? nil : { nav.back() }) {
            if let f = data {
                NavyCard {
                    Text(l("Net sales", "صافي المبيعات")).carStyle(.labelMedium, color: CarColors.tealGlow)
                    BigNumber(text: money(f.netAfterRefundsFils), color: .white, size: 32)
                    Text("\(f.receipts) \(l("receipts", "إيصال")) · \(f.refunds) \(l("refunds", "استرجاع"))")
                        .carStyle(.bodyMedium, color: CarColors.onNavyMuted)
                }
                GlassCard {
                    SectionTitle(text: l("By payment method", "حسب طريقة الدفع"))
                    KeyValue(label: l("Cash", "نقدي"), value: money(f.byMethod.cashFils))
                    KeyValue(label: "KNET", value: money(f.byMethod.knetFils))
                    KeyValue(label: l("Card", "بطاقة"), value: money(f.byMethod.cardFils))
                    KeyValue(label: l("Tax collected", "الضريبة"), value: money(f.taxFils))
                    KeyValue(label: l("Refunds", "الاسترجاعات"), value: money(f.refundsFils), valueColor: CarColors.orange)
                }
                if !f.byMonth.isEmpty {
                    GlassCard(spacing: 8) {
                        Text(l("Monthly trend", "الاتجاه الشهري")).carStyle(.titleMedium, color: CarColors.navy)
                        Sparkline(values: f.byMonth.map { Double($0.revenueFils) / 1000.0 })
                    }
                }
                GlassCard(padding: 8) {
                    CarRow(l("Payments & corrections", "المدفوعات والتصحيحات"), subtitle: "24", icon: "banknote") { nav.open(.payments) }
                    CarRow(l("Cash drawer close", "إغلاق الخزينة"), subtitle: "S11", icon: "tray.full") { nav.open(.drawer) }
                }
            } else {
                GlassCard { CarLinearProgress() }
            }
        }
        .task {
            let today = isoToday()
            if case .success(let f) = await repo.call({ try await $0.financeDashboard(from: isoDaysAgo(30), to: today) }) { data = f }
        }
    }
}

/* ========================================================================= 24 payments */

struct PaymentsScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var tab = 0
    @State private var items: [Movement] = []

    private let kinds = ["all", "payment", "refund"]

    var body: some View {
        CarPage(title: l("Payments & corrections", "المدفوعات والتصحيحات"), subtitle: "24", onBack: nav.back) {
            SegmentedTabs(options: [l("All", "الكل"), l("Payments", "المدفوعات"), l("Refunds", "الاسترجاعات")], selected: tab) { i in
                tab = i
                Task { await load() }
            }
            if items.isEmpty {
                EmptyHint(text: l("No movements recorded.", "لا توجد حركات مسجلة."), icon: "banknote")
            } else {
                GlassCard(padding: 8) {
                    ForEach(items) { m in
                        CarRow("\(m.receipt) · \(m.plateKey)", subtitle: "\(m.method.uppercased()) · \(shortDate(m.at))", icon: m.kind == "refund" ? "arrow.uturn.backward" : "banknote") {
                            Text(money(m.amountFils)).carStyle(.titleMedium, color: m.kind == "refund" ? CarColors.orange : CarColors.teal)
                        }
                    }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        if case .success(let p) = await repo.call({ try await $0.movements(kind: kinds[tab]) }) { items = p.items }
    }
}

/* ====================================================================== S11 cash drawer */

struct CashDrawerScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var branches: [Branch] = []
    @State private var selectedBranch: Branch? = nil
    @State private var drawer: CashDrawer? = nil
    @State private var counted = ""
    @State private var note = ""
    @State private var closing = false
    @State private var error: UiError? = nil

    var body: some View {
        CarPage(
            title: l("Cash drawer close", "إغلاق الخزينة"),
            subtitle: drawer?.date ?? "S11",
            onBack: nav.back,
            bottomBar: {
                if let d = drawer, d.status != "closed" {
                    FloatingActionBar {
                        CarPrimaryButton(l("Close drawer", "إغلاق الخزينة"), loading: closing, enabled: parseFils(counted) != nil) {
                            closeDrawer(d)
                        }
                    }
                }
            }
        ) {
            ErrorBanner(error: error)
            if !branches.isEmpty {
                CarDropdown(label: l("Branch", "الفرع"), options: branches, selected: selectedBranch, onSelect: { b in
                    selectedBranch = b; Task { await loadDrawer(b.id) }
                }, display: { $0.name }, icon: "building.2")
            }
            if let d = drawer {
                GlassCard {
                    HStack {
                        Text(l("Drawer status", "حالة الخزينة")).carStyle(.titleMedium, color: CarColors.navy)
                        Spacer()
                        StatusPill(text: d.status, color: d.status == "closed" ? CarColors.teal : CarColors.amber)
                    }
                    HairDivider()
                    KeyValue(label: l("Opening float", "الرصيد الافتتاحي"), value: money(d.openingFloatFils))
                    KeyValue(label: l("Cash sales", "المبيعات النقدية"), value: money(d.cashSalesFils))
                    KeyValue(label: l("Cash refunds", "الاسترجاعات النقدية"), value: money(d.cashRefundsFils), valueColor: CarColors.orange)
                    KeyValue(label: l("Expected in drawer", "المتوقع في الخزينة"), value: money(d.expectedFils), strong: true, valueColor: CarColors.teal)
                    HairDivider()
                    KeyValue(label: "KNET", value: money(d.knetFils))
                    KeyValue(label: l("Card", "بطاقة"), value: money(d.cardFils))
                }
                if d.status != "closed" {
                    GlassCard(spacing: 12) {
                        SoftField(label: l("Counted cash (KWD)", "النقد المعدود (د.ك)"), value: $counted, icon: "banknote", keyboard: .decimal)
                        SoftField(label: l("Note (optional)", "ملاحظة"), value: $note, icon: "note.text")
                    }
                }
            }
        }
        .task {
            if case .success(let list) = await repo.call({ try await $0.branches() }) {
                branches = list.items
                selectedBranch = list.items.first
                if let first = list.items.first { await loadDrawer(first.id) }
            }
        }
    }

    private func loadDrawer(_ branchId: String) async {
        if case .success(let d) = await repo.call({ try await $0.cashDrawer(branchId: branchId) }) {
            drawer = d
            counted = String(format: "%.3f", Double(d.expectedFils) / 1000.0)
        }
    }

    private func closeDrawer(_ d: CashDrawer) {
        guard let fils = parseFils(counted) else { return }
        closing = true; error = nil
        Task {
            let req = DrawerCloseRequest(branchId: d.branchId, countedFils: fils, leftFils: d.openingFloatFils, openingFloatFils: d.openingFloatFils, note: note.isEmpty ? nil : note)
            let res = await repo.call { try await $0.closeDrawer(req, key: UUID().uuidString) }
            closing = false
            switch res {
            case .success(let updated): drawer = updated
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

func isoToday() -> String {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
    return f.string(from: Date())
}

func isoDaysAgo(_ days: Int) -> String {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
    return f.string(from: Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date())
}
