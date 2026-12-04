import Foundation

/* Phase 7: dashboards (16, 23), performance (18), payments list (24), cash drawer (S11). Money is always in fils. */

struct TrendPoint: Codable, Sendable, Hashable {
    var day: String; var revenueFils: Int64 = 0; var receipts: Int = 0
    enum CodingKeys: String, CodingKey { case day, revenueFils, receipts }
    init(day: String, revenueFils: Int64 = 0, receipts: Int = 0) { self.day = day; self.revenueFils = revenueFils; self.receipts = receipts }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = try c.decode(String.self, forKey: .day)
        revenueFils = try c.decodeIfPresent(Int64.self, forKey: .revenueFils) ?? 0
        receipts = try c.decodeIfPresent(Int.self, forKey: .receipts) ?? 0
    }
}

struct TopService: Codable, Sendable, Hashable, Identifiable {
    var id: String { serviceId }
    var serviceId: String; var nameEn: String; var nameAr: String? = nil; var qty: Int = 0; var revenueFils: Int64 = 0
    enum CodingKeys: String, CodingKey { case serviceId, nameEn, nameAr, qty, revenueFils }
    init(serviceId: String, nameEn: String, nameAr: String? = nil, qty: Int = 0, revenueFils: Int64 = 0) {
        self.serviceId = serviceId; self.nameEn = nameEn; self.nameAr = nameAr; self.qty = qty; self.revenueFils = revenueFils
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        serviceId = try c.decode(String.self, forKey: .serviceId)
        nameEn = try c.decode(String.self, forKey: .nameEn)
        nameAr = try c.decodeIfPresent(String.self, forKey: .nameAr)
        qty = try c.decodeIfPresent(Int.self, forKey: .qty) ?? 0
        revenueFils = try c.decodeIfPresent(Int64.self, forKey: .revenueFils) ?? 0
    }
}

struct LiveOrders: Codable, Sendable, Hashable {
    var open: Int = 0; var working: Int = 0; var ready: Int = 0
    enum CodingKeys: String, CodingKey { case open, working, ready }
    init(open: Int = 0, working: Int = 0, ready: Int = 0) { self.open = open; self.working = working; self.ready = ready }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        open = try c.decodeIfPresent(Int.self, forKey: .open) ?? 0
        working = try c.decodeIfPresent(Int.self, forKey: .working) ?? 0
        ready = try c.decodeIfPresent(Int.self, forKey: .ready) ?? 0
    }
}

struct DashAttendance: Codable, Sendable, Hashable {
    var present: Int = 0; var late: Int = 0; var team: Int = 0
    enum CodingKeys: String, CodingKey { case present, late, team }
    init(present: Int = 0, late: Int = 0, team: Int = 0) { self.present = present; self.late = late; self.team = team }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        present = try c.decodeIfPresent(Int.self, forKey: .present) ?? 0
        late = try c.decodeIfPresent(Int.self, forKey: .late) ?? 0
        team = try c.decodeIfPresent(Int.self, forKey: .team) ?? 0
    }
}

struct OwnerDashboard: Codable, Sendable, Hashable {
    var range: String; var from: String; var to: String
    var revenueFils: Int64 = 0; var receipts: Int = 0; var averageTicketFils: Int64 = 0; var refundsFils: Int64 = 0
    var previousRevenueFils: Int64 = 0; var changePct: Double? = nil
    var trend: [TrendPoint] = []; var topServices: [TopService] = []
    var orders: LiveOrders = LiveOrders(); var attendance: DashAttendance = DashAttendance(); var averageOrderMinutes: Int? = nil

    enum CodingKeys: String, CodingKey {
        case range, from, to, revenueFils, receipts, averageTicketFils, refundsFils, previousRevenueFils, changePct, trend, topServices, orders, attendance, averageOrderMinutes
    }
    init(range: String, from: String, to: String, revenueFils: Int64 = 0, receipts: Int = 0, averageTicketFils: Int64 = 0, refundsFils: Int64 = 0, previousRevenueFils: Int64 = 0, changePct: Double? = nil, trend: [TrendPoint] = [], topServices: [TopService] = [], orders: LiveOrders = LiveOrders(), attendance: DashAttendance = DashAttendance(), averageOrderMinutes: Int? = nil) {
        self.range = range; self.from = from; self.to = to; self.revenueFils = revenueFils; self.receipts = receipts
        self.averageTicketFils = averageTicketFils; self.refundsFils = refundsFils; self.previousRevenueFils = previousRevenueFils
        self.changePct = changePct; self.trend = trend; self.topServices = topServices; self.orders = orders
        self.attendance = attendance; self.averageOrderMinutes = averageOrderMinutes
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        range = try c.decode(String.self, forKey: .range)
        from = try c.decode(String.self, forKey: .from)
        to = try c.decode(String.self, forKey: .to)
        revenueFils = try c.decodeIfPresent(Int64.self, forKey: .revenueFils) ?? 0
        receipts = try c.decodeIfPresent(Int.self, forKey: .receipts) ?? 0
        averageTicketFils = try c.decodeIfPresent(Int64.self, forKey: .averageTicketFils) ?? 0
        refundsFils = try c.decodeIfPresent(Int64.self, forKey: .refundsFils) ?? 0
        previousRevenueFils = try c.decodeIfPresent(Int64.self, forKey: .previousRevenueFils) ?? 0
        changePct = try c.decodeIfPresent(Double.self, forKey: .changePct)
        trend = try c.decodeIfPresent([TrendPoint].self, forKey: .trend) ?? []
        topServices = try c.decodeIfPresent([TopService].self, forKey: .topServices) ?? []
        orders = try c.decodeIfPresent(LiveOrders.self, forKey: .orders) ?? LiveOrders()
        attendance = try c.decodeIfPresent(DashAttendance.self, forKey: .attendance) ?? DashAttendance()
        averageOrderMinutes = try c.decodeIfPresent(Int.self, forKey: .averageOrderMinutes)
    }
}

struct FinanceByMethod: Codable, Sendable, Hashable {
    var cashFils: Int64 = 0; var knetFils: Int64 = 0; var cardFils: Int64 = 0; var cashRefundsFils: Int64 = 0
    enum CodingKeys: String, CodingKey { case cashFils, knetFils, cardFils, cashRefundsFils }
    init(cashFils: Int64 = 0, knetFils: Int64 = 0, cardFils: Int64 = 0, cashRefundsFils: Int64 = 0) {
        self.cashFils = cashFils; self.knetFils = knetFils; self.cardFils = cardFils; self.cashRefundsFils = cashRefundsFils
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cashFils = try c.decodeIfPresent(Int64.self, forKey: .cashFils) ?? 0
        knetFils = try c.decodeIfPresent(Int64.self, forKey: .knetFils) ?? 0
        cardFils = try c.decodeIfPresent(Int64.self, forKey: .cardFils) ?? 0
        cashRefundsFils = try c.decodeIfPresent(Int64.self, forKey: .cashRefundsFils) ?? 0
    }
}

struct FinanceBranch: Codable, Sendable, Hashable, Identifiable {
    var id: String { branchId }
    var branchId: String; var branch: String; var revenueFils: Int64 = 0; var receipts: Int = 0; var refundsFils: Int64 = 0
    enum CodingKeys: String, CodingKey { case branchId, branch, revenueFils, receipts, refundsFils }
    init(branchId: String, branch: String, revenueFils: Int64 = 0, receipts: Int = 0, refundsFils: Int64 = 0) {
        self.branchId = branchId; self.branch = branch; self.revenueFils = revenueFils; self.receipts = receipts; self.refundsFils = refundsFils
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        branchId = try c.decode(String.self, forKey: .branchId)
        branch = try c.decode(String.self, forKey: .branch)
        revenueFils = try c.decodeIfPresent(Int64.self, forKey: .revenueFils) ?? 0
        receipts = try c.decodeIfPresent(Int.self, forKey: .receipts) ?? 0
        refundsFils = try c.decodeIfPresent(Int64.self, forKey: .refundsFils) ?? 0
    }
}

struct FinanceMonth: Codable, Sendable, Hashable {
    var period: String; var revenueFils: Int64 = 0; var refundsFils: Int64 = 0
    enum CodingKeys: String, CodingKey { case period, revenueFils, refundsFils }
    init(period: String, revenueFils: Int64 = 0, refundsFils: Int64 = 0) { self.period = period; self.revenueFils = revenueFils; self.refundsFils = refundsFils }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        period = try c.decode(String.self, forKey: .period)
        revenueFils = try c.decodeIfPresent(Int64.self, forKey: .revenueFils) ?? 0
        refundsFils = try c.decodeIfPresent(Int64.self, forKey: .refundsFils) ?? 0
    }
}

struct DrawerSummary: Codable, Sendable, Hashable {
    var closes: Int = 0; var differenceFils: Int64 = 0; var shortFils: Int64 = 0; var overFils: Int64 = 0
    enum CodingKeys: String, CodingKey { case closes, differenceFils, shortFils, overFils }
    init(closes: Int = 0, differenceFils: Int64 = 0, shortFils: Int64 = 0, overFils: Int64 = 0) {
        self.closes = closes; self.differenceFils = differenceFils; self.shortFils = shortFils; self.overFils = overFils
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        closes = try c.decodeIfPresent(Int.self, forKey: .closes) ?? 0
        differenceFils = try c.decodeIfPresent(Int64.self, forKey: .differenceFils) ?? 0
        shortFils = try c.decodeIfPresent(Int64.self, forKey: .shortFils) ?? 0
        overFils = try c.decodeIfPresent(Int64.self, forKey: .overFils) ?? 0
    }
}

struct FinanceDashboard: Codable, Sendable, Hashable {
    var from: String; var to: String; var receipts: Int = 0; var grossFils: Int64 = 0; var taxFils: Int64 = 0; var netSalesFils: Int64 = 0
    var refunds: Int = 0; var refundsFils: Int64 = 0; var netAfterRefundsFils: Int64 = 0
    var byMethod: FinanceByMethod = FinanceByMethod(); var byBranch: [FinanceBranch] = []; var byMonth: [FinanceMonth] = []; var drawer: DrawerSummary = DrawerSummary()

    enum CodingKeys: String, CodingKey { case from, to, receipts, grossFils, taxFils, netSalesFils, refunds, refundsFils, netAfterRefundsFils, byMethod, byBranch, byMonth, drawer }
    init(from: String, to: String, receipts: Int = 0, grossFils: Int64 = 0, taxFils: Int64 = 0, netSalesFils: Int64 = 0, refunds: Int = 0, refundsFils: Int64 = 0, netAfterRefundsFils: Int64 = 0, byMethod: FinanceByMethod = FinanceByMethod(), byBranch: [FinanceBranch] = [], byMonth: [FinanceMonth] = [], drawer: DrawerSummary = DrawerSummary()) {
        self.from = from; self.to = to; self.receipts = receipts; self.grossFils = grossFils; self.taxFils = taxFils; self.netSalesFils = netSalesFils
        self.refunds = refunds; self.refundsFils = refundsFils; self.netAfterRefundsFils = netAfterRefundsFils; self.byMethod = byMethod
        self.byBranch = byBranch; self.byMonth = byMonth; self.drawer = drawer
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        from = try c.decode(String.self, forKey: .from)
        to = try c.decode(String.self, forKey: .to)
        receipts = try c.decodeIfPresent(Int.self, forKey: .receipts) ?? 0
        grossFils = try c.decodeIfPresent(Int64.self, forKey: .grossFils) ?? 0
        taxFils = try c.decodeIfPresent(Int64.self, forKey: .taxFils) ?? 0
        netSalesFils = try c.decodeIfPresent(Int64.self, forKey: .netSalesFils) ?? 0
        refunds = try c.decodeIfPresent(Int.self, forKey: .refunds) ?? 0
        refundsFils = try c.decodeIfPresent(Int64.self, forKey: .refundsFils) ?? 0
        netAfterRefundsFils = try c.decodeIfPresent(Int64.self, forKey: .netAfterRefundsFils) ?? 0
        byMethod = try c.decodeIfPresent(FinanceByMethod.self, forKey: .byMethod) ?? FinanceByMethod()
        byBranch = try c.decodeIfPresent([FinanceBranch].self, forKey: .byBranch) ?? []
        byMonth = try c.decodeIfPresent([FinanceMonth].self, forKey: .byMonth) ?? []
        drawer = try c.decodeIfPresent(DrawerSummary.self, forKey: .drawer) ?? DrawerSummary()
    }
}

struct WorkerPerformance: Codable, Sendable, Hashable, Identifiable {
    var id: String { userId }
    var userId: String; var name: String; var servicesDone: Int = 0; var ordersTouched: Int = 0; var serviceRevenueFils: Int64 = 0
    var workedServiceMinutes: Int = 0; var averageServiceMinutes: Int? = nil; var daysPresent: Int = 0; var lateDays: Int = 0
    var lateMinutes: Int = 0; var minutesOnSite: Int = 0

    enum CodingKeys: String, CodingKey { case userId, name, servicesDone, ordersTouched, serviceRevenueFils, workedServiceMinutes, averageServiceMinutes, daysPresent, lateDays, lateMinutes, minutesOnSite }
    init(userId: String, name: String, servicesDone: Int = 0, ordersTouched: Int = 0, serviceRevenueFils: Int64 = 0, workedServiceMinutes: Int = 0, averageServiceMinutes: Int? = nil, daysPresent: Int = 0, lateDays: Int = 0, lateMinutes: Int = 0, minutesOnSite: Int = 0) {
        self.userId = userId; self.name = name; self.servicesDone = servicesDone; self.ordersTouched = ordersTouched; self.serviceRevenueFils = serviceRevenueFils
        self.workedServiceMinutes = workedServiceMinutes; self.averageServiceMinutes = averageServiceMinutes; self.daysPresent = daysPresent
        self.lateDays = lateDays; self.lateMinutes = lateMinutes; self.minutesOnSite = minutesOnSite
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        userId = try c.decode(String.self, forKey: .userId)
        name = try c.decode(String.self, forKey: .name)
        servicesDone = try c.decodeIfPresent(Int.self, forKey: .servicesDone) ?? 0
        ordersTouched = try c.decodeIfPresent(Int.self, forKey: .ordersTouched) ?? 0
        serviceRevenueFils = try c.decodeIfPresent(Int64.self, forKey: .serviceRevenueFils) ?? 0
        workedServiceMinutes = try c.decodeIfPresent(Int.self, forKey: .workedServiceMinutes) ?? 0
        averageServiceMinutes = try c.decodeIfPresent(Int.self, forKey: .averageServiceMinutes)
        daysPresent = try c.decodeIfPresent(Int.self, forKey: .daysPresent) ?? 0
        lateDays = try c.decodeIfPresent(Int.self, forKey: .lateDays) ?? 0
        lateMinutes = try c.decodeIfPresent(Int.self, forKey: .lateMinutes) ?? 0
        minutesOnSite = try c.decodeIfPresent(Int.self, forKey: .minutesOnSite) ?? 0
    }
}

struct PerformanceReport: Codable, Sendable, Hashable {
    var from: String; var to: String; var workers: [WorkerPerformance] = []
    enum CodingKeys: String, CodingKey { case from, to, workers }
    init(from: String, to: String, workers: [WorkerPerformance] = []) { self.from = from; self.to = to; self.workers = workers }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        from = try c.decode(String.self, forKey: .from)
        to = try c.decode(String.self, forKey: .to)
        workers = try c.decodeIfPresent([WorkerPerformance].self, forKey: .workers) ?? []
    }
}

struct Movement: Codable, Sendable, Hashable, Identifiable {
    var id: String; var kind: String; var method: String; var amountFils: Int64; var at: String; var receiptId: String; var receipt: String
    var refundNumber: String? = nil; var reason: String? = nil; var by: String? = nil; var branch: String = ""; var plateKey: String = ""

    enum CodingKeys: String, CodingKey { case id, kind, method, amountFils, at, receiptId, receipt, refundNumber, reason, by, branch, plateKey }
    init(id: String, kind: String, method: String, amountFils: Int64, at: String, receiptId: String, receipt: String, refundNumber: String? = nil, reason: String? = nil, by: String? = nil, branch: String = "", plateKey: String = "") {
        self.id = id; self.kind = kind; self.method = method; self.amountFils = amountFils; self.at = at; self.receiptId = receiptId; self.receipt = receipt
        self.refundNumber = refundNumber; self.reason = reason; self.by = by; self.branch = branch; self.plateKey = plateKey
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(String.self, forKey: .kind)
        method = try c.decode(String.self, forKey: .method)
        amountFils = try c.decode(Int64.self, forKey: .amountFils)
        at = try c.decode(String.self, forKey: .at)
        receiptId = try c.decode(String.self, forKey: .receiptId)
        receipt = try c.decode(String.self, forKey: .receipt)
        refundNumber = try c.decodeIfPresent(String.self, forKey: .refundNumber)
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
        by = try c.decodeIfPresent(String.self, forKey: .by)
        branch = try c.decodeIfPresent(String.self, forKey: .branch) ?? ""
        plateKey = try c.decodeIfPresent(String.self, forKey: .plateKey) ?? ""
    }
}

struct MovementPage: Codable, Sendable, Hashable {
    var items: [Movement] = []; var nextCursor: String? = nil
    enum CodingKeys: String, CodingKey { case items, nextCursor }
    init(items: [Movement] = [], nextCursor: String? = nil) { self.items = items; self.nextCursor = nextCursor }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([Movement].self, forKey: .items) ?? []
        nextCursor = try c.decodeIfPresent(String.self, forKey: .nextCursor)
    }
}

struct CashDrawer: Codable, Sendable, Hashable {
    var status: String; var branchId: String; var date: String
    var openingFloatFils: Int64 = 0; var cashSalesFils: Int64 = 0; var cashRefundsFils: Int64 = 0; var expectedFils: Int64 = 0
    var knetFils: Int64 = 0; var cardFils: Int64 = 0; var receipts: Int = 0; var previousLeftFils: Int64? = nil
    var countedFils: Int64? = nil; var differenceFils: Int64? = nil; var leftFils: Int64? = nil; var note: String? = nil
    var closedBy: String? = nil; var closedAt: String? = nil; var noteAboveFils: Int64 = 1000

    enum CodingKeys: String, CodingKey {
        case status, branchId, date, openingFloatFils, cashSalesFils, cashRefundsFils, expectedFils, knetFils, cardFils, receipts, previousLeftFils, countedFils, differenceFils, leftFils, note, closedBy, closedAt, noteAboveFils
    }
    init(status: String, branchId: String, date: String, openingFloatFils: Int64 = 0, cashSalesFils: Int64 = 0, cashRefundsFils: Int64 = 0, expectedFils: Int64 = 0, knetFils: Int64 = 0, cardFils: Int64 = 0, receipts: Int = 0, previousLeftFils: Int64? = nil, countedFils: Int64? = nil, differenceFils: Int64? = nil, leftFils: Int64? = nil, note: String? = nil, closedBy: String? = nil, closedAt: String? = nil, noteAboveFils: Int64 = 1000) {
        self.status = status; self.branchId = branchId; self.date = date; self.openingFloatFils = openingFloatFils
        self.cashSalesFils = cashSalesFils; self.cashRefundsFils = cashRefundsFils; self.expectedFils = expectedFils
        self.knetFils = knetFils; self.cardFils = cardFils; self.receipts = receipts; self.previousLeftFils = previousLeftFils
        self.countedFils = countedFils; self.differenceFils = differenceFils; self.leftFils = leftFils; self.note = note
        self.closedBy = closedBy; self.closedAt = closedAt; self.noteAboveFils = noteAboveFils
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        status = try c.decode(String.self, forKey: .status)
        branchId = try c.decode(String.self, forKey: .branchId)
        date = try c.decode(String.self, forKey: .date)
        openingFloatFils = try c.decodeIfPresent(Int64.self, forKey: .openingFloatFils) ?? 0
        cashSalesFils = try c.decodeIfPresent(Int64.self, forKey: .cashSalesFils) ?? 0
        cashRefundsFils = try c.decodeIfPresent(Int64.self, forKey: .cashRefundsFils) ?? 0
        expectedFils = try c.decodeIfPresent(Int64.self, forKey: .expectedFils) ?? 0
        knetFils = try c.decodeIfPresent(Int64.self, forKey: .knetFils) ?? 0
        cardFils = try c.decodeIfPresent(Int64.self, forKey: .cardFils) ?? 0
        receipts = try c.decodeIfPresent(Int.self, forKey: .receipts) ?? 0
        previousLeftFils = try c.decodeIfPresent(Int64.self, forKey: .previousLeftFils)
        countedFils = try c.decodeIfPresent(Int64.self, forKey: .countedFils)
        differenceFils = try c.decodeIfPresent(Int64.self, forKey: .differenceFils)
        leftFils = try c.decodeIfPresent(Int64.self, forKey: .leftFils)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        closedBy = try c.decodeIfPresent(String.self, forKey: .closedBy)
        closedAt = try c.decodeIfPresent(String.self, forKey: .closedAt)
        noteAboveFils = try c.decodeIfPresent(Int64.self, forKey: .noteAboveFils) ?? 1000
    }
}

struct DrawerCloseRequest: Codable, Sendable, Hashable {
    var branchId: String; var countedFils: Int64; var leftFils: Int64? = nil; var openingFloatFils: Int64? = nil; var note: String? = nil
}
