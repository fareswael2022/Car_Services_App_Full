import Foundation

// Phase 4 DTOs: orders (11, 12, Orders tab, worker home) and the server plate fallback (07).

struct OrderVehicle: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var plateKey: String
    var plateCode: String
    var plateNumber: String
    var make: String? = nil
    var model: String? = nil
    var year: Int? = nil
    var color: String? = nil

    var title: String {
        let parts = [make, model, year.map(String.init)].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? plateKey : parts.joined(separator: " ")
    }
}

struct Progress: Codable, Sendable, Hashable {
    var done: Int = 0; var total: Int = 0
    enum CodingKeys: String, CodingKey { case done, total }
    init(done: Int = 0, total: Int = 0) { self.done = done; self.total = total }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        done = try c.decodeIfPresent(Int.self, forKey: .done) ?? 0
        total = try c.decodeIfPresent(Int.self, forKey: .total) ?? 0
    }
}

struct OrderSummary: Codable, Sendable, Hashable, Identifiable {
    var id: String; var number: String; var status: String; var problem: String? = nil; var totalFils: Int64 = 0
    var openedAt: String; var startedAt: String? = nil; var readyAt: String? = nil
    var elapsedSeconds: Int64 = 0; var waitingSeconds: Int64 = 0; var version: Int = 0
    var branch: Ref? = nil; var vehicle: OrderVehicle; var customer: Ref? = nil; var lead: Ref? = nil
    var services: [String] = []; var assignees: [String] = []; var progress: Progress = Progress()

    enum CodingKeys: String, CodingKey {
        case id, number, status, problem, totalFils, openedAt, startedAt, readyAt, elapsedSeconds, waitingSeconds, version, branch, vehicle, customer, lead, services, assignees, progress
    }
    init(id: String, number: String, status: String, problem: String? = nil, totalFils: Int64 = 0, openedAt: String, startedAt: String? = nil, readyAt: String? = nil, elapsedSeconds: Int64 = 0, waitingSeconds: Int64 = 0, version: Int = 0, branch: Ref? = nil, vehicle: OrderVehicle, customer: Ref? = nil, lead: Ref? = nil, services: [String] = [], assignees: [String] = [], progress: Progress = Progress()) {
        self.id = id; self.number = number; self.status = status; self.problem = problem; self.totalFils = totalFils; self.openedAt = openedAt
        self.startedAt = startedAt; self.readyAt = readyAt; self.elapsedSeconds = elapsedSeconds; self.waitingSeconds = waitingSeconds
        self.version = version; self.branch = branch; self.vehicle = vehicle; self.customer = customer; self.lead = lead
        self.services = services; self.assignees = assignees; self.progress = progress
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        number = try c.decode(String.self, forKey: .number)
        status = try c.decode(String.self, forKey: .status)
        problem = try c.decodeIfPresent(String.self, forKey: .problem)
        totalFils = try c.decodeIfPresent(Int64.self, forKey: .totalFils) ?? 0
        openedAt = try c.decode(String.self, forKey: .openedAt)
        startedAt = try c.decodeIfPresent(String.self, forKey: .startedAt)
        readyAt = try c.decodeIfPresent(String.self, forKey: .readyAt)
        elapsedSeconds = try c.decodeIfPresent(Int64.self, forKey: .elapsedSeconds) ?? 0
        waitingSeconds = try c.decodeIfPresent(Int64.self, forKey: .waitingSeconds) ?? 0
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        branch = try c.decodeIfPresent(Ref.self, forKey: .branch)
        vehicle = try c.decode(OrderVehicle.self, forKey: .vehicle)
        customer = try c.decodeIfPresent(Ref.self, forKey: .customer)
        lead = try c.decodeIfPresent(Ref.self, forKey: .lead)
        services = try c.decodeIfPresent([String].self, forKey: .services) ?? []
        assignees = try c.decodeIfPresent([String].self, forKey: .assignees) ?? []
        progress = try c.decodeIfPresent(Progress.self, forKey: .progress) ?? Progress()
    }
}

struct OrderList: Codable, Sendable, Hashable {
    var items: [OrderSummary] = []; var counts: [String: Int] = [:]; var nextCursor: String? = nil; var serverTime: String? = nil
    enum CodingKeys: String, CodingKey { case items, counts, nextCursor, serverTime }
    init(items: [OrderSummary] = [], counts: [String: Int] = [:], nextCursor: String? = nil, serverTime: String? = nil) {
        self.items = items; self.counts = counts; self.nextCursor = nextCursor; self.serverTime = serverTime
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([OrderSummary].self, forKey: .items) ?? []
        counts = try c.decodeIfPresent([String: Int].self, forKey: .counts) ?? [:]
        nextCursor = try c.decodeIfPresent(String.self, forKey: .nextCursor)
        serverTime = try c.decodeIfPresent(String.self, forKey: .serverTime)
    }
}

struct PartOutcome: Codable, Sendable, Hashable {
    var part: String; var outcome: String; var note: String? = nil; var at: String? = nil
}

struct OrderItem: Codable, Sendable, Hashable, Identifiable {
    var id: String; var serviceId: String; var nameEn: String; var nameAr: String? = nil; var qty: Int = 1
    var unitPriceFils: Int64 = 0; var lineTotalFils: Int64 = 0; var taxFils: Int64 = 0; var partIds: [String] = []
    var status: String = "pending"; var paused: Bool = false; var assignee: Ref? = nil; var workedSeconds: Int64 = 0
    var running: Bool = false; var startedAt: String? = nil; var doneAt: String? = nil; var note: String? = nil
    var version: Int = 0; var outcomes: [PartOutcome] = []

    enum CodingKeys: String, CodingKey {
        case id, serviceId, nameEn, nameAr, qty, unitPriceFils, lineTotalFils, taxFils, partIds, status, paused, assignee, workedSeconds, running, startedAt, doneAt, note, version, outcomes
    }
    init(id: String, serviceId: String, nameEn: String, nameAr: String? = nil, qty: Int = 1, unitPriceFils: Int64 = 0, lineTotalFils: Int64 = 0, taxFils: Int64 = 0, partIds: [String] = [], status: String = "pending", paused: Bool = false, assignee: Ref? = nil, workedSeconds: Int64 = 0, running: Bool = false, startedAt: String? = nil, doneAt: String? = nil, note: String? = nil, version: Int = 0, outcomes: [PartOutcome] = []) {
        self.id = id; self.serviceId = serviceId; self.nameEn = nameEn; self.nameAr = nameAr; self.qty = qty
        self.unitPriceFils = unitPriceFils; self.lineTotalFils = lineTotalFils; self.taxFils = taxFils; self.partIds = partIds
        self.status = status; self.paused = paused; self.assignee = assignee; self.workedSeconds = workedSeconds
        self.running = running; self.startedAt = startedAt; self.doneAt = doneAt; self.note = note; self.version = version; self.outcomes = outcomes
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        serviceId = try c.decode(String.self, forKey: .serviceId)
        nameEn = try c.decode(String.self, forKey: .nameEn)
        nameAr = try c.decodeIfPresent(String.self, forKey: .nameAr)
        qty = try c.decodeIfPresent(Int.self, forKey: .qty) ?? 1
        unitPriceFils = try c.decodeIfPresent(Int64.self, forKey: .unitPriceFils) ?? 0
        lineTotalFils = try c.decodeIfPresent(Int64.self, forKey: .lineTotalFils) ?? 0
        taxFils = try c.decodeIfPresent(Int64.self, forKey: .taxFils) ?? 0
        partIds = try c.decodeIfPresent([String].self, forKey: .partIds) ?? []
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "pending"
        paused = try c.decodeIfPresent(Bool.self, forKey: .paused) ?? false
        assignee = try c.decodeIfPresent(Ref.self, forKey: .assignee)
        workedSeconds = try c.decodeIfPresent(Int64.self, forKey: .workedSeconds) ?? 0
        running = try c.decodeIfPresent(Bool.self, forKey: .running) ?? false
        startedAt = try c.decodeIfPresent(String.self, forKey: .startedAt)
        doneAt = try c.decodeIfPresent(String.self, forKey: .doneAt)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        outcomes = try c.decodeIfPresent([PartOutcome].self, forKey: .outcomes) ?? []
    }
}

struct OrderEvent: Codable, Sendable, Hashable { var kind: String; var itemId: String? = nil; var at: String; var by: String? = nil }

struct OrderPermissions: Codable, Sendable, Hashable {
    var cancel: Bool = false
    enum CodingKeys: String, CodingKey { case cancel }
    init(cancel: Bool = false) { self.cancel = cancel }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cancel = try c.decodeIfPresent(Bool.self, forKey: .cancel) ?? false
    }
}

struct OrderDetail: Codable, Sendable, Hashable, Identifiable {
    var id: String; var number: String; var status: String; var problem: String? = nil; var mileage: Int? = nil
    var subtotalFils: Int64 = 0; var taxFils: Int64 = 0; var totalFils: Int64 = 0
    var openedAt: String; var startedAt: String? = nil; var readyAt: String? = nil; var cancelReason: String? = nil
    var elapsedSeconds: Int64 = 0; var version: Int = 0; var branch: Ref? = nil; var lead: Ref? = nil
    var vehicle: OrderVehicle; var customer: Ref? = nil; var items: [OrderItem] = []; var progress: Progress = Progress()
    var canMarkReady: Bool = false; var events: [OrderEvent] = []; var serverTime: String? = nil; var permissions: OrderPermissions = OrderPermissions()

    enum CodingKeys: String, CodingKey {
        case id, number, status, problem, mileage, subtotalFils, taxFils, totalFils, openedAt, startedAt, readyAt, cancelReason, elapsedSeconds, version, branch, lead, vehicle, customer, items, progress, canMarkReady, events, serverTime, permissions
    }
    init(id: String, number: String, status: String, problem: String? = nil, mileage: Int? = nil, subtotalFils: Int64 = 0, taxFils: Int64 = 0, totalFils: Int64 = 0, openedAt: String, startedAt: String? = nil, readyAt: String? = nil, cancelReason: String? = nil, elapsedSeconds: Int64 = 0, version: Int = 0, branch: Ref? = nil, lead: Ref? = nil, vehicle: OrderVehicle, customer: Ref? = nil, items: [OrderItem] = [], progress: Progress = Progress(), canMarkReady: Bool = false, events: [OrderEvent] = [], serverTime: String? = nil, permissions: OrderPermissions = OrderPermissions()) {
        self.id = id; self.number = number; self.status = status; self.problem = problem; self.mileage = mileage
        self.subtotalFils = subtotalFils; self.taxFils = taxFils; self.totalFils = totalFils; self.openedAt = openedAt
        self.startedAt = startedAt; self.readyAt = readyAt; self.cancelReason = cancelReason; self.elapsedSeconds = elapsedSeconds
        self.version = version; self.branch = branch; self.lead = lead; self.vehicle = vehicle; self.customer = customer
        self.items = items; self.progress = progress; self.canMarkReady = canMarkReady; self.events = events
        self.serverTime = serverTime; self.permissions = permissions
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        number = try c.decode(String.self, forKey: .number)
        status = try c.decode(String.self, forKey: .status)
        problem = try c.decodeIfPresent(String.self, forKey: .problem)
        mileage = try c.decodeIfPresent(Int.self, forKey: .mileage)
        subtotalFils = try c.decodeIfPresent(Int64.self, forKey: .subtotalFils) ?? 0
        taxFils = try c.decodeIfPresent(Int64.self, forKey: .taxFils) ?? 0
        totalFils = try c.decodeIfPresent(Int64.self, forKey: .totalFils) ?? 0
        openedAt = try c.decode(String.self, forKey: .openedAt)
        startedAt = try c.decodeIfPresent(String.self, forKey: .startedAt)
        readyAt = try c.decodeIfPresent(String.self, forKey: .readyAt)
        cancelReason = try c.decodeIfPresent(String.self, forKey: .cancelReason)
        elapsedSeconds = try c.decodeIfPresent(Int64.self, forKey: .elapsedSeconds) ?? 0
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        branch = try c.decodeIfPresent(Ref.self, forKey: .branch)
        lead = try c.decodeIfPresent(Ref.self, forKey: .lead)
        vehicle = try c.decode(OrderVehicle.self, forKey: .vehicle)
        customer = try c.decodeIfPresent(Ref.self, forKey: .customer)
        items = try c.decodeIfPresent([OrderItem].self, forKey: .items) ?? []
        progress = try c.decodeIfPresent(Progress.self, forKey: .progress) ?? Progress()
        canMarkReady = try c.decodeIfPresent(Bool.self, forKey: .canMarkReady) ?? false
        events = try c.decodeIfPresent([OrderEvent].self, forKey: .events) ?? []
        serverTime = try c.decodeIfPresent(String.self, forKey: .serverTime)
        permissions = try c.decodeIfPresent(OrderPermissions.self, forKey: .permissions) ?? OrderPermissions()
    }
}

struct ItemInput: Codable, Sendable, Hashable { var serviceId: String; var qty: Int? = nil; var assigneeId: String? = nil }

struct OrderCreateRequest: Codable, Sendable, Hashable {
    var vehicleId: String; var items: [ItemInput]; var problem: String? = nil; var mileage: Int? = nil; var assigneeId: String? = nil; var plateScanId: String? = nil
}

struct ItemPatch: Codable, Sendable, Hashable { var qty: Int? = nil; var assigneeId: String? = nil; var note: String? = nil }
struct DoneRequest: Codable, Sendable, Hashable { var outcomes: [PartOutcome] = []; var note: String? = nil }

struct Assignee: Codable, Sendable, Hashable, Identifiable {
    var id: String; var name: String; var jobTitle: String? = nil; var roles: [String] = []; var openJobs: Int = 0; var isMe: Bool = false
    enum CodingKeys: String, CodingKey { case id, name, jobTitle, roles, openJobs, isMe }
    init(id: String, name: String, jobTitle: String? = nil, roles: [String] = [], openJobs: Int = 0, isMe: Bool = false) {
        self.id = id; self.name = name; self.jobTitle = jobTitle; self.roles = roles; self.openJobs = openJobs; self.isMe = isMe
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        jobTitle = try c.decodeIfPresent(String.self, forKey: .jobTitle)
        roles = try c.decodeIfPresent([String].self, forKey: .roles) ?? []
        openJobs = try c.decodeIfPresent(Int.self, forKey: .openJobs) ?? 0
        isMe = try c.decodeIfPresent(Bool.self, forKey: .isMe) ?? false
    }
}

struct PlateRecognition: Codable, Sendable, Hashable {
    var found: Bool = false; var plateKey: String? = nil; var confidence: Double = 0; var layout: String? = nil
    var modelVersion: String? = nil; var ms: Double = 0; var quota: Quota? = nil
    enum CodingKeys: String, CodingKey { case found, plateKey, confidence, layout, modelVersion, ms, quota }
    init(found: Bool = false, plateKey: String? = nil, confidence: Double = 0, layout: String? = nil, modelVersion: String? = nil, ms: Double = 0, quota: Quota? = nil) {
        self.found = found; self.plateKey = plateKey; self.confidence = confidence; self.layout = layout; self.modelVersion = modelVersion; self.ms = ms; self.quota = quota
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        found = try c.decodeIfPresent(Bool.self, forKey: .found) ?? false
        plateKey = try c.decodeIfPresent(String.self, forKey: .plateKey)
        confidence = try c.decodeIfPresent(Double.self, forKey: .confidence) ?? 0
        layout = try c.decodeIfPresent(String.self, forKey: .layout)
        modelVersion = try c.decodeIfPresent(String.self, forKey: .modelVersion)
        ms = try c.decodeIfPresent(Double.self, forKey: .ms) ?? 0
        quota = try c.decodeIfPresent(Quota.self, forKey: .quota)
    }
}

struct AttachmentStart: Codable, Sendable, Hashable { var kind: String; var contentType: String; var sizeBytes: Int64; var durationMs: Int64? = nil }

struct AttachmentUpload: Codable, Sendable, Hashable, Identifiable {
    var id: String; var uploadUrl: String; var method: String = "PUT"; var headers: [String: String] = [:]
    enum CodingKeys: String, CodingKey { case id, uploadUrl, method, headers }
    init(id: String, uploadUrl: String, method: String = "PUT", headers: [String: String] = [:]) {
        self.id = id; self.uploadUrl = uploadUrl; self.method = method; self.headers = headers
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        uploadUrl = try c.decode(String.self, forKey: .uploadUrl)
        method = try c.decodeIfPresent(String.self, forKey: .method) ?? "PUT"
        headers = try c.decodeIfPresent([String: String].self, forKey: .headers) ?? [:]
    }
}

struct Attachment: Codable, Sendable, Hashable, Identifiable {
    var id: String; var kind: String; var contentType: String; var sizeBytes: Int64 = 0; var durationMs: Int64? = nil
    var status: String = "ready"; var createdAt: String? = nil; var by: String? = nil; var url: String? = nil
    enum CodingKeys: String, CodingKey { case id, kind, contentType, sizeBytes, durationMs, status, createdAt, by, url }
    init(id: String, kind: String, contentType: String, sizeBytes: Int64 = 0, durationMs: Int64? = nil, status: String = "ready", createdAt: String? = nil, by: String? = nil, url: String? = nil) {
        self.id = id; self.kind = kind; self.contentType = contentType; self.sizeBytes = sizeBytes; self.durationMs = durationMs
        self.status = status; self.createdAt = createdAt; self.by = by; self.url = url
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(String.self, forKey: .kind)
        contentType = try c.decode(String.self, forKey: .contentType)
        sizeBytes = try c.decodeIfPresent(Int64.self, forKey: .sizeBytes) ?? 0
        durationMs = try c.decodeIfPresent(Int64.self, forKey: .durationMs)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "ready"
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        by = try c.decodeIfPresent(String.self, forKey: .by)
        url = try c.decodeIfPresent(String.self, forKey: .url)
    }
}

struct DeletedResponse: Codable, Sendable, Hashable {
    var id: String; var deleted: Bool = true
    enum CodingKeys: String, CodingKey { case id, deleted }
    init(id: String, deleted: Bool = true) { self.id = id; self.deleted = deleted }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        deleted = try c.decodeIfPresent(Bool.self, forKey: .deleted) ?? true
    }
}

struct AiConsent: Codable, Sendable, Hashable {
    var plateTraining: Bool = false; var textVersion: String = "plate-training-v1"; var setAt: String? = nil
    enum CodingKeys: String, CodingKey { case plateTraining, textVersion, setAt }
    init(plateTraining: Bool = false, textVersion: String = "plate-training-v1", setAt: String? = nil) {
        self.plateTraining = plateTraining; self.textVersion = textVersion; self.setAt = setAt
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        plateTraining = try c.decodeIfPresent(Bool.self, forKey: .plateTraining) ?? false
        textVersion = try c.decodeIfPresent(String.self, forKey: .textVersion) ?? "plate-training-v1"
        setAt = try c.decodeIfPresent(String.self, forKey: .setAt)
    }
}

struct AiConsentRequest: Codable, Sendable, Hashable { var plateTraining: Bool; var acceptText: String? = nil }

struct TrainingUpload: Codable, Sendable, Hashable {
    var sampleId: String; var uploadUrl: String; var contentType: String = "image/jpeg"
    enum CodingKeys: String, CodingKey { case sampleId, uploadUrl, contentType }
    init(sampleId: String, uploadUrl: String, contentType: String = "image/jpeg") { self.sampleId = sampleId; self.uploadUrl = uploadUrl; self.contentType = contentType }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sampleId = try c.decode(String.self, forKey: .sampleId)
        uploadUrl = try c.decode(String.self, forKey: .uploadUrl)
        contentType = try c.decodeIfPresent(String.self, forKey: .contentType) ?? "image/jpeg"
    }
}
