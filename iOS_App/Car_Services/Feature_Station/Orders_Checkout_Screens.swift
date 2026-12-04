import SwiftUI

/* ============================================================================ Orders tab */

struct OrderSummaryCard: View {
    let order: OrderSummary
    let onClick: () -> Void

    private var statusColor: Color {
        switch order.status {
        case "in_progress": CarColors.teal
        case "ready": CarColors.orange
        case "closed": CarColors.navy
        case "cancelled": CarColors.outline
        default: CarColors.amber
        }
    }

    var body: some View {
        GlassCard(padding: 16, spacing: 10, onClick: onClick) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(order.number).carStyle(.labelMedium, color: CarColors.teal)
                    Text(order.vehicle.title).carStyle(.titleMedium, color: CarColors.navyInk)
                }
                Spacer()
                KuwaitPlate(code: order.vehicle.plateCode, number: order.vehicle.plateNumber, scale: 0.42)
            }
            if !order.services.isEmpty {
                Text(order.services.joined(separator: " · ")).carStyle(.bodyMedium, color: CarColors.textSecondary).lineLimit(2)
            }
            HStack {
                StatusPill(text: order.status.replacingOccurrences(of: "_", with: " "), color: statusColor)
                Spacer()
                Text("\(order.progress.done)/\(order.progress.total)").carStyle(.labelMedium, color: CarColors.textSecondary)
                Text(" · \(money(order.totalFils))").carStyle(.titleMedium, color: CarColors.navy)
            }
        }
    }
}

struct OrdersScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var filter = 0 // 0=active, 1=today, 2=all
    @State private var orders: [OrderSummary] = []
    @State private var loading = true

    private let scopes = ["active", "today", "all"]

    var body: some View {
        CarPage(
            title: l("Orders", "الطلبات"),
            actions: {
                GlassIconButton(icon: "plus", description: l("New order", "طلب جديد")) { nav.open(.scan) }
            }
        ) {
            SegmentedTabs(options: [l("Active", "نشطة"), l("Today", "اليوم"), l("All", "الكل")], selected: filter) { i in
                filter = i
                Task { await load() }
            }
            if loading && orders.isEmpty { GlassCard { CarLinearProgress() } }
            else if orders.isEmpty { EmptyHint(text: l("No orders here.", "لا توجد طلبات هنا."), icon: "doc.text") }
            else {
                ForEach(orders) { o in
                    OrderSummaryCard(order: o) {
                        nav.openOrder(o.id, screen: o.status == "ready" ? .checkout : .inProgress)
                    }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        if case .success(let list) = await repo.call({ try await $0.orders(scope: scopes[filter]) }) {
            orders = list.items
        }
        loading = false
    }
}

/* ======================================================================= 11 new order */

struct NewOrderScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var vehicle: Vehicle? = nil
    @State private var services: [ServiceItem] = []
    @State private var assignees: [Assignee] = []
    @State private var selectedIds: Set<String> = []
    @State private var assignee: Assignee? = nil
    @State private var problem = ""
    @State private var mileage = ""
    @State private var creating = false
    @State private var error: UiError? = nil

    private var totalFils: Int64 {
        services.filter { selectedIds.contains($0.id) }.reduce(0) { $0 + ($1.priceFils ?? 0) }
    }

    var body: some View {
        CarPage(
            title: l("Problem & repairs", "المشكلة والإصلاحات"),
            subtitle: "11",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    HStack {
                        Text(l("Estimated total", "الإجمالي التقديري")).carStyle(.bodyMedium, color: CarColors.textSecondary)
                        Spacer()
                        Text(money(totalFils)).carStyle(.headlineSmall, color: CarColors.navy)
                    }
                    CarPrimaryButton(l("Open work order", "فتح أمر عمل"), loading: creating, enabled: !selectedIds.isEmpty) {
                        create()
                    }
                }
            }
        ) {
            ErrorBanner(error: error)
            if let v = vehicle {
                GlassCard(padding: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(v.title).carStyle(.titleMedium, color: CarColors.navy)
                            Text(v.customer?.name ?? "—").carStyle(.bodyMedium, color: CarColors.textSecondary)
                        }
                        Spacer()
                        KuwaitPlate(code: v.plateCode, number: v.plateNumber, scale: 0.45)
                    }
                }
            }
            GlassCard(spacing: 12) {
                SoftField(label: l("Customer complaint / problem", "مشكلة العميل"), value: $problem, icon: "text.bubble", singleLine: false)
                SoftField(label: l("Current mileage (km)", "عداد المسافة"), value: $mileage, icon: "speedometer", keyboard: .number)
                if !assignees.isEmpty {
                    CarDropdown(label: l("Lead technician", "الفني المسؤول"), options: assignees, selected: assignee, onSelect: { assignee = $0 }, display: { $0.name }, icon: "person")
                }
            }
            SectionTitle(text: l("Select services", "اختر الخدمات"))
            GlassCard(padding: 8) {
                ForEach(services) { s in
                    let on = selectedIds.contains(s.id)
                    CarRow(isArabic ? (s.nameAr ?? s.nameEn) : s.nameEn,
                           subtitle: "\(s.durationMin) min · \(s.priceFils.map(money) ?? "—")",
                           icon: on ? "checkmark.circle.fill" : "wrench.and.screwdriver",
                           onClick: { if on { selectedIds.remove(s.id) } else { selectedIds.insert(s.id) } }) {
                        StatusPill(text: on ? l("Added", "مضاف") : l("Add", "إضافة"), color: on ? CarColors.teal : CarColors.outline)
                    }
                }
            }
        }
        .task {
            if let vid = nav.vehicleId, case .success(let v) = await repo.call({ try await $0.vehicle(id: vid) }) {
                vehicle = v
                if let m = v.mileage { mileage = "\(m)" }
            }
            if case .success(let list) = await repo.call({ try await $0.services() }) { services = list.filter { !$0.retired } }
            if case .success(let a) = await repo.call({ try await $0.assignees() }) { assignees = a; assignee = a.first }
        }
    }

    private func create() {
        guard let vid = nav.vehicleId else { return }
        creating = true; error = nil
        Task {
            let req = OrderCreateRequest(
                vehicleId: vid,
                items: selectedIds.map { ItemInput(serviceId: $0, qty: 1, assigneeId: assignee?.id) },
                problem: problem.isEmpty ? nil : problem,
                mileage: Int(mileage),
                assigneeId: assignee?.id,
                plateScanId: nav.scanId
            )
            let res = await repo.call { try await $0.createOrder(req) }
            creating = false
            switch res {
            case .success(let o): nav.openOrder(o.id, screen: .inProgress, replace: true)
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

/* ================================================================== 12 order in progress */

struct OrderScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var order: OrderDetail? = nil
    @State private var loading = true
    @State private var busy = false
    @State private var error: UiError? = nil

    var body: some View {
        CarPage(
            title: order?.number ?? l("Order in progress", "طلب قيد التنفيذ"),
            subtitle: order?.vehicle.title ?? "12",
            onBack: nav.back,
            bottomBar: {
                if let o = order {
                    FloatingActionBar {
                        if o.status == "ready" {
                            CarButton(l("Go to checkout", "الانتقال للدفع"), icon: "creditcard", tone: CarColors.teal) {
                                nav.openOrder(o.id, screen: .checkout)
                            }
                        } else if o.status == "closed" {
                            CarButton(l("View receipt", "عرض الإيصال"), icon: "doc.text") {
                                nav.openOrder(o.id, screen: .paid)
                            }
                        } else if o.canMarkReady {
                            CarPrimaryButton(l("Mark ready for checkout", "جاهز للدفع"), loading: busy) { markReady(o.id) }
                        }
                    }
                }
            }
        ) {
            ErrorBanner(error: error)
            if loading && order == nil { GlassCard { CarLinearProgress() } }
            if let o = order {
                NavyCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            StatusPill(text: o.status.replacingOccurrences(of: "_", with: " "), color: CarColors.tealGlow)
                            Spacer().frame(height: 4)
                            Text(money(o.totalFils)).carStyle(.displaySmall, color: .white)
                            Text("\(o.progress.done) / \(o.progress.total) \(l("jobs done", "أعمال مكتملة"))")
                                .carStyle(.bodyMedium, color: CarColors.onNavyMuted)
                        }
                        Spacer()
                        KuwaitPlate(code: o.vehicle.plateCode, number: o.vehicle.plateNumber, scale: 0.5)
                    }
                }

                if let prob = o.problem, !prob.isEmpty {
                    GlassCard(padding: 14) {
                        InfoLine(icon: "text.bubble", text: prob, color: CarColors.navyInk)
                    }
                }

                SectionTitle(text: l("Jobs", "الأعمال"))
                ForEach(o.items) { item in
                    GlassCard(padding: 14, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(isArabic ? (item.nameAr ?? item.nameEn) : item.nameEn).carStyle(.titleMedium, color: CarColors.navyInk)
                                Text("\(item.assignee?.name ?? l("Unassigned", "غير معين")) · \(money(item.lineTotalFils))")
                                    .carStyle(.bodyMedium, color: CarColors.textSecondary)
                            }
                            Spacer()
                            StatusPill(text: item.status, color: item.status == "done" ? CarColors.teal : (item.running ? CarColors.amber : CarColors.outline))
                        }
                        if item.status != "done" && item.status != "skipped" && o.status != "closed" && o.status != "cancelled" {
                            HStack(spacing: 8) {
                                if !item.running {
                                    GhostButton(l("Start", "بدء"), icon: "play.fill", color: CarColors.teal, fill: true) {
                                        act(orderId: o.id, item: item, kind: "start")
                                    }
                                } else {
                                    GhostButton(l("Pause", "إيقاف"), icon: "pause.fill", color: CarColors.amber, fill: true) {
                                        act(orderId: o.id, item: item, kind: "pause")
                                    }
                                }
                                GhostButton(l("Done", "تم"), icon: "checkmark", color: CarColors.navy, fill: true) {
                                    act(orderId: o.id, item: item, kind: "done")
                                }
                                GhostButton(l("Skip", "تخطي"), icon: "forward.end", color: CarColors.orange) {
                                    act(orderId: o.id, item: item, kind: "skip")
                                }
                            }
                        }
                    }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let oid = nav.orderId else { return }
        loading = true
        switch await repo.call({ try await $0.order(id: oid) }) {
        case .success(let o): order = o
        case .failure(let p): error = UiError(p.code, detail: p.detail)
        case .networkError: error = UiError("NETWORK")
        }
        loading = false
    }

    private func act(orderId: String, item: OrderItem, kind: String) {
        busy = true; error = nil
        Task {
            let outcomes = item.partIds.map { PartOutcome(part: $0, outcome: "repaired") }
            let res: ApiResult<OrderDetail> = await repo.call { api in
                switch kind {
                case "start": return try await api.startItem(id: orderId, itemId: item.id)
                case "pause": return try await api.pauseItem(id: orderId, itemId: item.id)
                case "done": return try await api.doneItem(id: orderId, itemId: item.id, DoneRequest(outcomes: outcomes))
                default: return try await api.skipItem(id: orderId, itemId: item.id, ReasonRequest(reason: "Skipped by technician"))
                }
            }
            busy = false
            switch res {
            case .success(let o): order = o
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError:
                OfflineQueue.shared.add(kind: kind, orderId: orderId, itemId: item.id, label: "\(item.nameEn) · \(kind)", done: kind == "done" ? DoneRequest(outcomes: outcomes) : nil)
                error = UiError("QUEUED")
            }
        }
    }

    private func markReady(_ id: String) {
        busy = true; error = nil
        Task {
            let res = await repo.call { try await $0.readyOrder(id: id) }
            busy = false
            switch res {
            case .success(let o): order = o
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

/* ================================================================ 13-15 checkout & paid */

struct CheckoutScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var order: OrderDetail? = nil

    var body: some View {
        CarPage(
            title: l("Checkout", "الدفع"),
            subtitle: order?.number ?? "13",
            onBack: nav.back,
            bottomBar: {
                if let o = order {
                    FloatingActionBar {
                        CarButton(l("Collect \(money(o.totalFils))", "تحصيل \(money(o.totalFils))"), icon: "creditcard", tone: CarColors.teal) {
                            nav.openOrder(o.id, screen: .payment)
                        }
                    }
                }
            }
        ) {
            if let o = order {
                GlassCard(spacing: 8) {
                    HStack {
                        Text(o.vehicle.title).carStyle(.titleMedium, color: CarColors.navy)
                        Spacer()
                        KuwaitPlate(code: o.vehicle.plateCode, number: o.vehicle.plateNumber, scale: 0.42)
                    }
                    HairDivider()
                    ForEach(o.items.filter { $0.status != "skipped" }) { item in
                        KeyValue(label: "\(item.nameEn) ×\(item.qty)", value: money(item.lineTotalFils))
                    }
                    HairDivider()
                    KeyValue(label: l("Subtotal", "المجموع الفرعي"), value: money(o.subtotalFils))
                    KeyValue(label: l("Tax", "الضريبة"), value: money(o.taxFils))
                    KeyValue(label: l("Total", "الإجمالي"), value: money(o.totalFils), strong: true, valueColor: CarColors.teal)
                }
            } else {
                GlassCard { CarLinearProgress() }
            }
        }
        .task {
            guard let oid = nav.orderId else { return }
            if case .success(let o) = await repo.call({ try await $0.order(id: oid) }) { order = o }
        }
    }
}

struct PaymentScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var order: OrderDetail? = nil
    @State private var method = 0 // 0=cash, 1=knet, 2=card
    @State private var tendered = ""
    @State private var reference = ""
    @State private var sendWhatsapp = true
    @State private var paying = false
    @State private var error: UiError? = nil
    @State private var idempotencyKey = UUID().uuidString

    private let methods = ["cash", "knet", "card"]

    var body: some View {
        CarPage(
            title: l("Payment & WhatsApp", "الدفع وواتساب"),
            subtitle: "14",
            onBack: nav.back,
            bottomBar: {
                if let o = order {
                    FloatingActionBar {
                        CarPrimaryButton(l("Confirm payment", "تأكيد الدفع"), loading: paying) { pay(o) }
                    }
                }
            }
        ) {
            ErrorBanner(error: error)
            if let o = order {
                NavyCard {
                    Text(l("Amount due", "المبلغ المستحق")).carStyle(.labelMedium, color: CarColors.tealGlow)
                    BigNumber(text: money(o.totalFils), color: .white, size: 34)
                }
                SegmentedTabs(options: [l("Cash", "نقدي"), "KNET", l("Card", "بطاقة")], selected: method) { method = $0 }
                GlassCard(spacing: 12) {
                    if method == 0 {
                        SoftField(label: l("Cash received (KWD)", "المبلغ المستلم (د.ك)"), value: $tendered, icon: "banknote", keyboard: .decimal)
                        if let t = parseFils(tendered), t >= o.totalFils {
                            KeyValue(label: l("Change", "الباقي"), value: money(t - o.totalFils), strong: true, valueColor: CarColors.teal)
                        }
                    } else {
                        SoftField(label: l("Approval / reference number", "رقم الموافقة / المرجع"), value: $reference, icon: "number")
                    }
                    BoundToggleRow(title: l("Send WhatsApp receipt", "إرسال الإيصال عبر واتساب"), icon: "message", checked: sendWhatsapp) {
                        sendWhatsapp = $0
                    }
                }
            }
        }
        .task {
            guard let oid = nav.orderId else { return }
            if case .success(let o) = await repo.call({ try await $0.order(id: oid) }) {
                order = o
                tendered = String(format: "%.3f", Double(o.totalFils) / 1000.0)
            }
        }
    }

    private func pay(_ o: OrderDetail) {
        paying = true; error = nil
        Task {
            let line = PaymentLine(
                method: methods[method],
                amountFils: o.totalFils,
                tenderedFils: method == 0 ? (parseFils(tendered) ?? o.totalFils) : nil,
                reference: method == 0 ? nil : reference
            )
            let req = CheckoutRequest(expectedTotalFils: o.totalFils, payments: [line], sendWhatsapp: sendWhatsapp)
            let res = await repo.call { try await $0.checkout(id: o.id, req, key: idempotencyKey) }
            paying = false
            switch res {
            case .success(let receipt):
                nav.lastReceiptId = receipt.id
                nav.openOrder(o.id, screen: .paid, replace: true)
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

struct PaidScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var receipt: Receipt? = nil
    @State private var whatsappMsg: String? = nil

    var body: some View {
        CarPage(
            title: l("Paid", "تم الدفع"),
            subtitle: receipt?.number ?? "15",
            onBack: nav.home,
            bottomBar: {
                FloatingActionBar {
                    CarButton(l("Done", "تم"), tone: CarColors.teal) { nav.home() }
                }
            }
        ) {
            if let r = receipt {
                GlassCard(spacing: 10) {
                    HStack { Spacer(); Glyph(icon: "checkmark.circle", size: 68, active: true, tint: CarColors.teal); Spacer() }
                    Text(money(r.totalFils)).carStyle(.displaySmall, color: CarColors.navy).frame(maxWidth: .infinity, alignment: .center)
                    Text("\(r.number) · \(r.plateKey)").carStyle(.labelMedium, color: CarColors.textSecondary).frame(maxWidth: .infinity, alignment: .center)
                    HairDivider()
                    ForEach(Array(r.lines.enumerated()), id: \.offset) { _, line in
                        KeyValue(label: "\(line.name) ×\(line.qty)", value: money(line.lineFils))
                    }
                    HairDivider()
                    KeyValue(label: l("Change", "الباقي"), value: money(r.changeFils))
                    KeyValue(label: l("WhatsApp", "واتساب"), value: r.whatsappStatus, valueColor: CarColors.teal)
                }
                if let msg = whatsappMsg {
                    StatusPill(text: msg, color: CarColors.teal)
                }
                GhostButton(l("Resend WhatsApp receipt", "إعادة إرسال عبر واتساب"), icon: "message", color: CarColors.teal, fill: true) {
                    Task {
                        if case .success = await repo.call({ try await $0.resendReceipt(id: r.id) }) {
                            whatsappMsg = l("Queued for WhatsApp", "تمت الإضافة لقائمة واتساب")
                        }
                    }
                }
            } else {
                GlassCard { CarLinearProgress() }
            }
        }
        .task {
            if let rid = nav.lastReceiptId, case .success(let r) = await repo.call({ try await $0.receipt(id: rid) }) {
                receipt = r
            } else if let oid = nav.orderId, case .success(let r) = await repo.call({ try await $0.orderReceipt(id: oid) }) {
                receipt = r
            }
        }
    }
}
