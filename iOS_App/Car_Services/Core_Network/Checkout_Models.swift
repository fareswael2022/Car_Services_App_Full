import Foundation

// Phase 5 DTOs: checkout (13, 14), receipt (15), refunds. Money in fils; "cash" | "knet" | "card".

struct PaymentLine: Codable, Sendable, Hashable {
    var method: String; var amountFils: Int64; var tenderedFils: Int64? = nil; var reference: String? = nil
}

struct CheckoutRequest: Codable, Sendable, Hashable {
    var expectedTotalFils: Int64; var payments: [PaymentLine]; var sendWhatsapp: Bool? = nil
}

struct ReceiptLine: Codable, Sendable, Hashable {
    var name: String; var nameAr: String? = nil; var qty: Int = 1; var unitFils: Int64 = 0; var lineFils: Int64 = 0; var taxFils: Int64 = 0
    enum CodingKeys: String, CodingKey { case name, nameAr, qty, unitFils, lineFils, taxFils }
    init(name: String, nameAr: String? = nil, qty: Int = 1, unitFils: Int64 = 0, lineFils: Int64 = 0, taxFils: Int64 = 0) {
        self.name = name; self.nameAr = nameAr; self.qty = qty; self.unitFils = unitFils; self.lineFils = lineFils; self.taxFils = taxFils
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        nameAr = try c.decodeIfPresent(String.self, forKey: .nameAr)
        qty = try c.decodeIfPresent(Int.self, forKey: .qty) ?? 1
        unitFils = try c.decodeIfPresent(Int64.self, forKey: .unitFils) ?? 0
        lineFils = try c.decodeIfPresent(Int64.self, forKey: .lineFils) ?? 0
        taxFils = try c.decodeIfPresent(Int64.self, forKey: .taxFils) ?? 0
    }
}

struct ReceiptPayment: Codable, Sendable, Hashable {
    var method: String; var amountFils: Int64; var tenderedFils: Int64? = nil; var reference: String? = nil; var at: String? = nil
}

struct ReceiptRefund: Codable, Sendable, Hashable {
    var number: String; var method: String; var amountFils: Int64; var reason: String; var at: String? = nil; var by: String? = nil
}

struct ReceiptPermissions: Codable, Sendable, Hashable {
    var refund: Bool = false
    enum CodingKeys: String, CodingKey { case refund }
    init(refund: Bool = false) { self.refund = refund }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        refund = try c.decodeIfPresent(Bool.self, forKey: .refund) ?? false
    }
}

struct Receipt: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var number: String
    var issuedAt: String
    var orderId: String
    var orderNumber: String
    var plateKey: String
    var station: String = ""
    var branch: String = ""
    var customer: String? = nil
    var cashier: String? = nil
    var lines: [ReceiptLine] = []
    var subtotalFils: Int64 = 0
    var taxFils: Int64 = 0
    var totalFils: Int64 = 0
    var changeFils: Int64 = 0
    var payments: [ReceiptPayment] = []
    var refunds: [ReceiptRefund] = []
    var refundedFils: Int64 = 0
    var refundableFils: Int64 = 0
    var whatsappQueued: Bool = false
    var pdfReady: Bool = false
    var whatsappStatus: String = "none"
    var permissions: ReceiptPermissions = ReceiptPermissions()

    enum CodingKeys: String, CodingKey {
        case id, number, issuedAt, orderId, orderNumber, plateKey, station, branch, customer, cashier, lines, subtotalFils, taxFils, totalFils, changeFils, payments, refunds, refundedFils, refundableFils, whatsappQueued, pdfReady, whatsappStatus, permissions
    }
    init(id: String, number: String, issuedAt: String, orderId: String, orderNumber: String, plateKey: String, station: String = "", branch: String = "", customer: String? = nil, cashier: String? = nil, lines: [ReceiptLine] = [], subtotalFils: Int64 = 0, taxFils: Int64 = 0, totalFils: Int64 = 0, changeFils: Int64 = 0, payments: [ReceiptPayment] = [], refunds: [ReceiptRefund] = [], refundedFils: Int64 = 0, refundableFils: Int64 = 0, whatsappQueued: Bool = false, pdfReady: Bool = false, whatsappStatus: String = "none", permissions: ReceiptPermissions = ReceiptPermissions()) {
        self.id = id; self.number = number; self.issuedAt = issuedAt; self.orderId = orderId; self.orderNumber = orderNumber; self.plateKey = plateKey
        self.station = station; self.branch = branch; self.customer = customer; self.cashier = cashier; self.lines = lines; self.subtotalFils = subtotalFils
        self.taxFils = taxFils; self.totalFils = totalFils; self.changeFils = changeFils; self.payments = payments; self.refunds = refunds
        self.refundedFils = refundedFils; self.refundableFils = refundableFils; self.whatsappQueued = whatsappQueued; self.pdfReady = pdfReady
        self.whatsappStatus = whatsappStatus; self.permissions = permissions
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        number = try c.decode(String.self, forKey: .number)
        issuedAt = try c.decode(String.self, forKey: .issuedAt)
        orderId = try c.decode(String.self, forKey: .orderId)
        orderNumber = try c.decode(String.self, forKey: .orderNumber)
        plateKey = try c.decode(String.self, forKey: .plateKey)
        station = try c.decodeIfPresent(String.self, forKey: .station) ?? ""
        branch = try c.decodeIfPresent(String.self, forKey: .branch) ?? ""
        customer = try c.decodeIfPresent(String.self, forKey: .customer)
        cashier = try c.decodeIfPresent(String.self, forKey: .cashier)
        lines = try c.decodeIfPresent([ReceiptLine].self, forKey: .lines) ?? []
        subtotalFils = try c.decodeIfPresent(Int64.self, forKey: .subtotalFils) ?? 0
        taxFils = try c.decodeIfPresent(Int64.self, forKey: .taxFils) ?? 0
        totalFils = try c.decodeIfPresent(Int64.self, forKey: .totalFils) ?? 0
        changeFils = try c.decodeIfPresent(Int64.self, forKey: .changeFils) ?? 0
        payments = try c.decodeIfPresent([ReceiptPayment].self, forKey: .payments) ?? []
        refunds = try c.decodeIfPresent([ReceiptRefund].self, forKey: .refunds) ?? []
        refundedFils = try c.decodeIfPresent(Int64.self, forKey: .refundedFils) ?? 0
        refundableFils = try c.decodeIfPresent(Int64.self, forKey: .refundableFils) ?? 0
        whatsappQueued = try c.decodeIfPresent(Bool.self, forKey: .whatsappQueued) ?? false
        pdfReady = try c.decodeIfPresent(Bool.self, forKey: .pdfReady) ?? false
        whatsappStatus = try c.decodeIfPresent(String.self, forKey: .whatsappStatus) ?? "none"
        permissions = try c.decodeIfPresent(ReceiptPermissions.self, forKey: .permissions) ?? ReceiptPermissions()
    }
}

struct SignedLink: Codable, Sendable, Hashable {
    var url: String; var locale: String? = nil; var expiresInSeconds: Int = 300
    enum CodingKeys: String, CodingKey { case url, locale, expiresInSeconds }
    init(url: String, locale: String? = nil, expiresInSeconds: Int = 300) { self.url = url; self.locale = locale; self.expiresInSeconds = expiresInSeconds }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        url = try c.decode(String.self, forKey: .url)
        locale = try c.decodeIfPresent(String.self, forKey: .locale)
        expiresInSeconds = try c.decodeIfPresent(Int.self, forKey: .expiresInSeconds) ?? 300
    }
}

struct RefundRequest: Codable, Sendable, Hashable {
    var amountFils: Int64; var method: String; var reason: String; var reference: String? = nil
}

struct Queued: Codable, Sendable, Hashable {
    var queued: Bool = true
    enum CodingKeys: String, CodingKey { case queued }
    init(queued: Bool = true) { self.queued = queued }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        queued = try c.decodeIfPresent(Bool.self, forKey: .queued) ?? true
    }
}
