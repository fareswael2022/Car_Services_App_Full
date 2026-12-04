import Foundation

// Phase 3 DTOs: services + prices (20), customers (Cars tab, 22), vehicles (08, 09, 10, 22), plate scan log (07).
// Money is always in fils (1 KWD = 1000 fils) as Int64; shown with 3 decimals.

struct Ref: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var name: String? = nil
}

/* ------------------------------------------------------------------------------- services */

struct ServiceItem: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var code: String
    var nameEn: String
    var nameAr: String? = nil
    var description: String? = nil
    var category: Ref? = nil
    var durationMin: Int = 30
    var taxCode: String = "standard"
    var partIds: [String] = []
    var retired: Bool = false
    var version: Int = 0
    var priceFils: Int64? = nil
    var generalPriceFils: Int64? = nil
    var branchPriceFils: Int64? = nil
    var priceSince: String? = nil

    enum CodingKeys: String, CodingKey {
        case id, code, nameEn, nameAr, description, category, durationMin, taxCode, partIds, retired, version, priceFils, generalPriceFils, branchPriceFils, priceSince
    }
    init(id: String, code: String, nameEn: String, nameAr: String? = nil, description: String? = nil, category: Ref? = nil, durationMin: Int = 30, taxCode: String = "standard", partIds: [String] = [], retired: Bool = false, version: Int = 0, priceFils: Int64? = nil, generalPriceFils: Int64? = nil, branchPriceFils: Int64? = nil, priceSince: String? = nil) {
        self.id = id; self.code = code; self.nameEn = nameEn; self.nameAr = nameAr; self.description = description; self.category = category
        self.durationMin = durationMin; self.taxCode = taxCode; self.partIds = partIds; self.retired = retired; self.version = version
        self.priceFils = priceFils; self.generalPriceFils = generalPriceFils; self.branchPriceFils = branchPriceFils; self.priceSince = priceSince
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        code = try c.decode(String.self, forKey: .code)
        nameEn = try c.decode(String.self, forKey: .nameEn)
        nameAr = try c.decodeIfPresent(String.self, forKey: .nameAr)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        category = try c.decodeIfPresent(Ref.self, forKey: .category)
        durationMin = try c.decodeIfPresent(Int.self, forKey: .durationMin) ?? 30
        taxCode = try c.decodeIfPresent(String.self, forKey: .taxCode) ?? "standard"
        partIds = try c.decodeIfPresent([String].self, forKey: .partIds) ?? []
        retired = try c.decodeIfPresent(Bool.self, forKey: .retired) ?? false
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        priceFils = try c.decodeIfPresent(Int64.self, forKey: .priceFils)
        generalPriceFils = try c.decodeIfPresent(Int64.self, forKey: .generalPriceFils)
        branchPriceFils = try c.decodeIfPresent(Int64.self, forKey: .branchPriceFils)
        priceSince = try c.decodeIfPresent(String.self, forKey: .priceSince)
    }
}

struct ServiceCreateRequest: Codable, Sendable, Hashable {
    var nameEn: String; var nameAr: String? = nil; var durationMin: Int? = nil; var priceFils: Int64? = nil; var partIds: [String]? = nil
}

struct PriceRequest: Codable, Sendable, Hashable {
    var priceFils: Int64; var branchId: String? = nil; var effectiveFrom: String? = nil
}

struct PriceEntry: Codable, Sendable, Hashable, Identifiable {
    var id: String; var branchId: String? = nil; var branchName: String? = nil; var priceFils: Int64; var effectiveFrom: String; var effectiveTo: String? = nil
}

/* ------------------------------------------------------------------------------ customers */

struct CustomerInput: Codable, Sendable, Hashable {
    var name: String; var phone: String? = nil; var preferredLocale: String? = nil; var whatsappOptIn: Bool? = nil
}

struct CustomerSummary: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var name: String
    var phone: String? = nil
    var preferredLocale: String = "ar"
    var whatsappOptIn: Bool = false
    var vehicles: Int = 0
    var version: Int = 0
    var createdAt: String? = nil
    var plates: [String] = []

    enum CodingKeys: String, CodingKey { case id, name, phone, preferredLocale, whatsappOptIn, vehicles, version, createdAt, plates }
    init(id: String, name: String, phone: String? = nil, preferredLocale: String = "ar", whatsappOptIn: Bool = false, vehicles: Int = 0, version: Int = 0, createdAt: String? = nil, plates: [String] = []) {
        self.id = id; self.name = name; self.phone = phone; self.preferredLocale = preferredLocale; self.whatsappOptIn = whatsappOptIn
        self.vehicles = vehicles; self.version = version; self.createdAt = createdAt; self.plates = plates
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        preferredLocale = try c.decodeIfPresent(String.self, forKey: .preferredLocale) ?? "ar"
        whatsappOptIn = try c.decodeIfPresent(Bool.self, forKey: .whatsappOptIn) ?? false
        vehicles = try c.decodeIfPresent(Int.self, forKey: .vehicles) ?? 0
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        plates = try c.decodeIfPresent([String].self, forKey: .plates) ?? []
    }
}

struct CustomerSearch: Codable, Sendable, Hashable {
    var mode: String = "recent"; var items: [CustomerSummary] = []
    enum CodingKeys: String, CodingKey { case mode, items }
    init(mode: String = "recent", items: [CustomerSummary] = []) { self.mode = mode; self.items = items }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? "recent"
        items = try c.decodeIfPresent([CustomerSummary].self, forKey: .items) ?? []
    }
}

struct CustomerStats: Codable, Sendable, Hashable {
    var visits: Int = 0; var totalSpendFils: Int64 = 0; var lastVisitAt: String? = nil; var favouriteService: String? = nil
    enum CodingKeys: String, CodingKey { case visits, totalSpendFils, lastVisitAt, favouriteService }
    init(visits: Int = 0, totalSpendFils: Int64 = 0, lastVisitAt: String? = nil, favouriteService: String? = nil) {
        self.visits = visits; self.totalSpendFils = totalSpendFils; self.lastVisitAt = lastVisitAt; self.favouriteService = favouriteService
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        visits = try c.decodeIfPresent(Int.self, forKey: .visits) ?? 0
        totalSpendFils = try c.decodeIfPresent(Int64.self, forKey: .totalSpendFils) ?? 0
        lastVisitAt = try c.decodeIfPresent(String.self, forKey: .lastVisitAt)
        favouriteService = try c.decodeIfPresent(String.self, forKey: .favouriteService)
    }
}

struct CustomerDetail: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var name: String
    var phone: String? = nil
    var preferredLocale: String = "ar"
    var whatsappOptIn: Bool = false
    var notes: String? = nil
    var anonymized: Bool = false
    var version: Int = 0
    var createdAt: String? = nil
    var vehicles: [Vehicle] = []
    var stats: CustomerStats = CustomerStats()

    enum CodingKeys: String, CodingKey { case id, name, phone, preferredLocale, whatsappOptIn, notes, anonymized, version, createdAt, vehicles, stats }
    init(id: String, name: String, phone: String? = nil, preferredLocale: String = "ar", whatsappOptIn: Bool = false, notes: String? = nil, anonymized: Bool = false, version: Int = 0, createdAt: String? = nil, vehicles: [Vehicle] = [], stats: CustomerStats = CustomerStats()) {
        self.id = id; self.name = name; self.phone = phone; self.preferredLocale = preferredLocale; self.whatsappOptIn = whatsappOptIn
        self.notes = notes; self.anonymized = anonymized; self.version = version; self.createdAt = createdAt; self.vehicles = vehicles; self.stats = stats
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        preferredLocale = try c.decodeIfPresent(String.self, forKey: .preferredLocale) ?? "ar"
        whatsappOptIn = try c.decodeIfPresent(Bool.self, forKey: .whatsappOptIn) ?? false
        notes = try c.decodeIfPresent(String.self, forKey: .notes)
        anonymized = try c.decodeIfPresent(Bool.self, forKey: .anonymized) ?? false
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        vehicles = try c.decodeIfPresent([Vehicle].self, forKey: .vehicles) ?? []
        stats = try c.decodeIfPresent(CustomerStats.self, forKey: .stats) ?? CustomerStats()
    }
}

struct ConsentRequest: Codable, Sendable, Hashable { var whatsappOptIn: Bool }

/* ------------------------------------------------------------------------------- vehicles */

struct Owner: Codable, Sendable, Hashable { var customerId: String; var name: String; var from: String? = nil; var to: String? = nil }

struct Vehicle: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var plateKey: String
    var plateCode: String
    var plateNumber: String
    var plateType: String = "private"
    var make: String? = nil
    var model: String? = nil
    var year: Int? = nil
    var color: String? = nil
    var bodyType: String? = nil
    var vin: String? = nil
    var mileage: Int? = nil
    var notes: String? = nil
    var version: Int = 0
    var createdAt: String? = nil
    var customer: Ref? = nil
    var owners: [Owner] = []

    var title: String {
        let parts = [make, model, year.map(String.init)].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? plateKey : parts.joined(separator: " ")
    }

    enum CodingKeys: String, CodingKey {
        case id, plateKey, plateCode, plateNumber, plateType, make, model, year, color, bodyType, vin, mileage, notes, version, createdAt, customer, owners
    }
    init(id: String, plateKey: String, plateCode: String, plateNumber: String, plateType: String = "private", make: String? = nil, model: String? = nil, year: Int? = nil, color: String? = nil, bodyType: String? = nil, vin: String? = nil, mileage: Int? = nil, notes: String? = nil, version: Int = 0, createdAt: String? = nil, customer: Ref? = nil, owners: [Owner] = []) {
        self.id = id; self.plateKey = plateKey; self.plateCode = plateCode; self.plateNumber = plateNumber; self.plateType = plateType
        self.make = make; self.model = model; self.year = year; self.color = color; self.bodyType = bodyType; self.vin = vin
        self.mileage = mileage; self.notes = notes; self.version = version; self.createdAt = createdAt; self.customer = customer; self.owners = owners
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        plateKey = try c.decode(String.self, forKey: .plateKey)
        plateCode = try c.decode(String.self, forKey: .plateCode)
        plateNumber = try c.decode(String.self, forKey: .plateNumber)
        plateType = try c.decodeIfPresent(String.self, forKey: .plateType) ?? "private"
        make = try c.decodeIfPresent(String.self, forKey: .make)
        model = try c.decodeIfPresent(String.self, forKey: .model)
        year = try c.decodeIfPresent(Int.self, forKey: .year)
        color = try c.decodeIfPresent(String.self, forKey: .color)
        bodyType = try c.decodeIfPresent(String.self, forKey: .bodyType)
        vin = try c.decodeIfPresent(String.self, forKey: .vin)
        mileage = try c.decodeIfPresent(Int.self, forKey: .mileage)
        notes = try c.decodeIfPresent(String.self, forKey: .notes)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        customer = try c.decodeIfPresent(Ref.self, forKey: .customer)
        owners = try c.decodeIfPresent([Owner].self, forKey: .owners) ?? []
    }
}

struct VehicleCreateRequest: Codable, Sendable, Hashable {
    var plate: String; var make: String? = nil; var model: String? = nil; var year: Int? = nil; var color: String? = nil
    var bodyType: String? = nil; var mileage: Int? = nil; var customerId: String? = nil; var newCustomer: CustomerInput? = nil
}

struct Visit: Codable, Sendable, Hashable, Identifiable {
    var id: String { orderId }
    var orderId: String; var number: String; var status: String; var openedAt: String; var closedAt: String? = nil
    var totalFils: Int64 = 0; var mileage: Int? = nil; var services: [String] = []; var workers: [String] = []; var followUps: [String] = []

    enum CodingKeys: String, CodingKey { case orderId, number, status, openedAt, closedAt, totalFils, mileage, services, workers, followUps }
    init(orderId: String, number: String, status: String, openedAt: String, closedAt: String? = nil, totalFils: Int64 = 0, mileage: Int? = nil, services: [String] = [], workers: [String] = [], followUps: [String] = []) {
        self.orderId = orderId; self.number = number; self.status = status; self.openedAt = openedAt; self.closedAt = closedAt
        self.totalFils = totalFils; self.mileage = mileage; self.services = services; self.workers = workers; self.followUps = followUps
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        orderId = try c.decode(String.self, forKey: .orderId)
        number = try c.decode(String.self, forKey: .number)
        status = try c.decode(String.self, forKey: .status)
        openedAt = try c.decode(String.self, forKey: .openedAt)
        closedAt = try c.decodeIfPresent(String.self, forKey: .closedAt)
        totalFils = try c.decodeIfPresent(Int64.self, forKey: .totalFils) ?? 0
        mileage = try c.decodeIfPresent(Int.self, forKey: .mileage)
        services = try c.decodeIfPresent([String].self, forKey: .services) ?? []
        workers = try c.decodeIfPresent([String].self, forKey: .workers) ?? []
        followUps = try c.decodeIfPresent([String].self, forKey: .followUps) ?? []
    }
}

struct VehicleHistory: Codable, Sendable, Hashable {
    var items: [Visit] = []; var hasPendingFollowUp: Bool = false
    enum CodingKeys: String, CodingKey { case items, hasPendingFollowUp }
    init(items: [Visit] = [], hasPendingFollowUp: Bool = false) { self.items = items; self.hasPendingFollowUp = hasPendingFollowUp }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([Visit].self, forKey: .items) ?? []
        hasPendingFollowUp = try c.decodeIfPresent(Bool.self, forKey: .hasPendingFollowUp) ?? false
    }
}

struct PartEvent: Codable, Sendable, Hashable {
    var at: String; var outcome: String; var service: String? = nil; var note: String? = nil; var worker: String? = nil; var orderNumber: String? = nil
}

struct PartStatus: Codable, Sendable, Hashable, Identifiable {
    var id: String { part }
    var part: String; var lastOutcome: String? = nil; var lastAt: String? = nil; var history: [PartEvent] = []
    enum CodingKeys: String, CodingKey { case part, lastOutcome, lastAt, history }
    init(part: String, lastOutcome: String? = nil, lastAt: String? = nil, history: [PartEvent] = []) {
        self.part = part; self.lastOutcome = lastOutcome; self.lastAt = lastAt; self.history = history
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        part = try c.decode(String.self, forKey: .part)
        lastOutcome = try c.decodeIfPresent(String.self, forKey: .lastOutcome)
        lastAt = try c.decodeIfPresent(String.self, forKey: .lastAt)
        history = try c.decodeIfPresent([PartEvent].self, forKey: .history) ?? []
    }
}

struct PartsMap: Codable, Sendable, Hashable {
    var parts: [PartStatus] = []
    enum CodingKeys: String, CodingKey { case parts }
    init(parts: [PartStatus] = []) { self.parts = parts }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        parts = try c.decodeIfPresent([PartStatus].self, forKey: .parts) ?? []
    }
}

/* ---------------------------------------------------------------------------- plate scans */

struct PlateScanRequest: Codable, Sendable, Hashable {
    var finalText: String; var ranOn: String; var predictedText: String? = nil; var confidence: Double? = nil
    var modelVersion: String? = nil; var branchId: String? = nil; var hasPhoto: Bool? = nil
}

struct Quota: Codable, Sendable, Hashable {
    var used: Int = 0; var limit: Int? = nil
    enum CodingKeys: String, CodingKey { case used, limit }
    init(used: Int = 0, limit: Int? = nil) { self.used = used; self.limit = limit }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        used = try c.decodeIfPresent(Int.self, forKey: .used) ?? 0
        limit = try c.decodeIfPresent(Int.self, forKey: .limit)
    }
}

struct OpenOrderRef: Codable, Sendable, Hashable, Identifiable { var id: String; var number: String; var status: String }

struct PlateScanResult: Codable, Sendable, Hashable {
    var scanId: String? = nil
    var plateKey: String
    var wasCorrected: Bool = false
    var vehicle: Vehicle? = nil
    var openOrder: OpenOrderRef? = nil
    var quota: Quota? = nil
    var trainingUpload: TrainingUpload? = nil

    enum CodingKeys: String, CodingKey { case scanId, plateKey, wasCorrected, vehicle, openOrder, quota, trainingUpload }
    init(scanId: String? = nil, plateKey: String, wasCorrected: Bool = false, vehicle: Vehicle? = nil, openOrder: OpenOrderRef? = nil, quota: Quota? = nil, trainingUpload: TrainingUpload? = nil) {
        self.scanId = scanId; self.plateKey = plateKey; self.wasCorrected = wasCorrected; self.vehicle = vehicle
        self.openOrder = openOrder; self.quota = quota; self.trainingUpload = trainingUpload
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        scanId = try c.decodeIfPresent(String.self, forKey: .scanId)
        plateKey = try c.decode(String.self, forKey: .plateKey)
        wasCorrected = try c.decodeIfPresent(Bool.self, forKey: .wasCorrected) ?? false
        vehicle = try c.decodeIfPresent(Vehicle.self, forKey: .vehicle)
        openOrder = try c.decodeIfPresent(OpenOrderRef.self, forKey: .openOrder)
        quota = try c.decodeIfPresent(Quota.self, forKey: .quota)
        trainingUpload = try c.decodeIfPresent(TrainingUpload.self, forKey: .trainingUpload)
    }
}
