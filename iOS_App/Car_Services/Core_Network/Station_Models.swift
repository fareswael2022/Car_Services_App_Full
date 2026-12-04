import Foundation

// Phase 2 DTOs: station set-up (S3), branches + geofence (S4), workers (W1-W7), face enrolment (W4).

struct StationInfo: Codable, Sendable, Hashable {
    var code: String; var displayName: String; var currency: String = "KWD"; var timeZone: String = "Asia/Kuwait"; var defaultLocale: String = "ar"
    enum CodingKeys: String, CodingKey { case code, displayName, currency, timeZone, defaultLocale }
    init(code: String, displayName: String, currency: String = "KWD", timeZone: String = "Asia/Kuwait", defaultLocale: String = "ar") {
        self.code = code; self.displayName = displayName; self.currency = currency; self.timeZone = timeZone; self.defaultLocale = defaultLocale
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = try c.decode(String.self, forKey: .code)
        displayName = try c.decode(String.self, forKey: .displayName)
        currency = try c.decodeIfPresent(String.self, forKey: .currency) ?? "KWD"
        timeZone = try c.decodeIfPresent(String.self, forKey: .timeZone) ?? "Asia/Kuwait"
        defaultLocale = try c.decodeIfPresent(String.self, forKey: .defaultLocale) ?? "ar"
    }
}

struct StationProfile: Codable, Sendable, Hashable {
    var displayNameAr: String? = nil; var phone: String? = nil; var address: String? = nil; var governorate: String? = nil
}

struct TaxSettings: Codable, Sendable, Hashable {
    var enabled: Bool = false; var ratePct: Double = 0; var pricesIncludeTax: Bool = true
    enum CodingKeys: String, CodingKey { case enabled, ratePct, pricesIncludeTax }
    init(enabled: Bool = false, ratePct: Double = 0, pricesIncludeTax: Bool = true) {
        self.enabled = enabled; self.ratePct = ratePct; self.pricesIncludeTax = pricesIncludeTax
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        ratePct = try c.decodeIfPresent(Double.self, forKey: .ratePct) ?? 0
        pricesIncludeTax = try c.decodeIfPresent(Bool.self, forKey: .pricesIncludeTax) ?? true
    }
}

struct SetupSteps: Codable, Sendable, Hashable {
    var details: Bool = false; var tax: Bool = false; var branch: Bool = false
    enum CodingKeys: String, CodingKey { case details, tax, branch }
    init(details: Bool = false, tax: Bool = false, branch: Bool = false) { self.details = details; self.tax = tax; self.branch = branch }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        details = try c.decodeIfPresent(Bool.self, forKey: .details) ?? false
        tax = try c.decodeIfPresent(Bool.self, forKey: .tax) ?? false
        branch = try c.decodeIfPresent(Bool.self, forKey: .branch) ?? false
    }
}

struct SetupState: Codable, Sendable, Hashable {
    var station: StationInfo; var profile: StationProfile = StationProfile(); var tax: TaxSettings = TaxSettings()
    var steps: SetupSteps = SetupSteps(); var completedAt: String? = nil; var version: Int = 0; var nextStep: String? = nil
    enum CodingKeys: String, CodingKey { case station, profile, tax, steps, completedAt, version, nextStep }
    init(station: StationInfo, profile: StationProfile = StationProfile(), tax: TaxSettings = TaxSettings(), steps: SetupSteps = SetupSteps(), completedAt: String? = nil, version: Int = 0, nextStep: String? = nil) {
        self.station = station; self.profile = profile; self.tax = tax; self.steps = steps; self.completedAt = completedAt; self.version = version; self.nextStep = nextStep
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        station = try c.decode(StationInfo.self, forKey: .station)
        profile = try c.decodeIfPresent(StationProfile.self, forKey: .profile) ?? StationProfile()
        tax = try c.decodeIfPresent(TaxSettings.self, forKey: .tax) ?? TaxSettings()
        steps = try c.decodeIfPresent(SetupSteps.self, forKey: .steps) ?? SetupSteps()
        completedAt = try c.decodeIfPresent(String.self, forKey: .completedAt)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        nextStep = try c.decodeIfPresent(String.self, forKey: .nextStep)
    }
}

struct SeatUsage: Codable, Sendable, Hashable {
    var used: Int = 0; var limit: Int? = nil
    enum CodingKeys: String, CodingKey { case used, limit }
    init(used: Int = 0, limit: Int? = nil) { self.used = used; self.limit = limit }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        used = try c.decodeIfPresent(Int.self, forKey: .used) ?? 0
        limit = try c.decodeIfPresent(Int.self, forKey: .limit)
    }
}

struct UsageResponse: Codable, Sendable, Hashable {
    var workers: SeatUsage = SeatUsage(); var branches: SeatUsage = SeatUsage()
    enum CodingKeys: String, CodingKey { case workers, branches }
    init(workers: SeatUsage = SeatUsage(), branches: SeatUsage = SeatUsage()) { self.workers = workers; self.branches = branches }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        workers = try c.decodeIfPresent(SeatUsage.self, forKey: .workers) ?? SeatUsage()
        branches = try c.decodeIfPresent(SeatUsage.self, forKey: .branches) ?? SeatUsage()
    }
}

/* ------------------------------------------------------------------------------ S4 branches */

struct Geofence: Codable, Sendable, Hashable {
    var lat: Double; var lng: Double; var radiusM: Int = 100; var polygon: [[Double]]? = nil
    enum CodingKeys: String, CodingKey { case lat, lng, radiusM, polygon }
    init(lat: Double, lng: Double, radiusM: Int = 100, polygon: [[Double]]? = nil) { self.lat = lat; self.lng = lng; self.radiusM = radiusM; self.polygon = polygon }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lat = try c.decode(Double.self, forKey: .lat)
        lng = try c.decode(Double.self, forKey: .lng)
        radiusM = try c.decodeIfPresent(Int.self, forKey: .radiusM) ?? 100
        polygon = try c.decodeIfPresent([[Double]].self, forKey: .polygon)
    }
}

struct Branch: Codable, Sendable, Hashable, Identifiable {
    var id: String; var name: String; var address: String? = nil; var phone: String? = nil; var receiptPrefix: String? = nil
    var isActive: Bool = true; var version: Int = 0; var workers: Int = 0; var geofence: Geofence? = nil; var warnings: [String] = []
    enum CodingKeys: String, CodingKey { case id, name, address, phone, receiptPrefix, isActive, version, workers, geofence, warnings }
    init(id: String, name: String, address: String? = nil, phone: String? = nil, receiptPrefix: String? = nil, isActive: Bool = true, version: Int = 0, workers: Int = 0, geofence: Geofence? = nil, warnings: [String] = []) {
        self.id = id; self.name = name; self.address = address; self.phone = phone; self.receiptPrefix = receiptPrefix
        self.isActive = isActive; self.version = version; self.workers = workers; self.geofence = geofence; self.warnings = warnings
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        address = try c.decodeIfPresent(String.self, forKey: .address)
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        receiptPrefix = try c.decodeIfPresent(String.self, forKey: .receiptPrefix)
        isActive = try c.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        workers = try c.decodeIfPresent(Int.self, forKey: .workers) ?? 0
        geofence = try c.decodeIfPresent(Geofence.self, forKey: .geofence)
        warnings = try c.decodeIfPresent([String].self, forKey: .warnings) ?? []
    }
}

struct BranchList: Codable, Sendable, Hashable {
    var items: [Branch] = []; var usage: SeatUsage = SeatUsage()
    enum CodingKeys: String, CodingKey { case items, usage }
    init(items: [Branch] = [], usage: SeatUsage = SeatUsage()) { self.items = items; self.usage = usage }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([Branch].self, forKey: .items) ?? []
        usage = try c.decodeIfPresent(SeatUsage.self, forKey: .usage) ?? SeatUsage()
    }
}

struct BranchCreateRequest: Codable, Sendable, Hashable {
    var name: String; var address: String? = nil; var phone: String? = nil; var receiptPrefix: String? = nil; var geofence: Geofence? = nil
}

struct BranchPatchRequest: Codable, Sendable, Hashable {
    var name: String? = nil; var address: String? = nil; var phone: String? = nil; var isActive: Bool? = nil
}

/* ------------------------------------------------------------------------------- workers */

struct BranchRef: Codable, Sendable, Hashable, Identifiable { var id: String; var name: String? = nil }

struct WorkerSummary: Codable, Sendable, Hashable, Identifiable {
    var id: String; var username: String; var employeeCode: String; var fullNameEn: String; var fullNameAr: String? = nil
    var jobTitle: String? = nil; var status: String; var roles: [String] = []; var primaryBranch: BranchRef? = nil
    var faceEnrolled: Bool = false; var lastLoginAt: String? = nil
    enum CodingKeys: String, CodingKey { case id, username, employeeCode, fullNameEn, fullNameAr, jobTitle, status, roles, primaryBranch, faceEnrolled, lastLoginAt }
    init(id: String, username: String, employeeCode: String, fullNameEn: String, fullNameAr: String? = nil, jobTitle: String? = nil, status: String, roles: [String] = [], primaryBranch: BranchRef? = nil, faceEnrolled: Bool = false, lastLoginAt: String? = nil) {
        self.id = id; self.username = username; self.employeeCode = employeeCode; self.fullNameEn = fullNameEn; self.fullNameAr = fullNameAr
        self.jobTitle = jobTitle; self.status = status; self.roles = roles; self.primaryBranch = primaryBranch; self.faceEnrolled = faceEnrolled; self.lastLoginAt = lastLoginAt
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        username = try c.decode(String.self, forKey: .username)
        employeeCode = try c.decode(String.self, forKey: .employeeCode)
        fullNameEn = try c.decode(String.self, forKey: .fullNameEn)
        fullNameAr = try c.decodeIfPresent(String.self, forKey: .fullNameAr)
        jobTitle = try c.decodeIfPresent(String.self, forKey: .jobTitle)
        status = try c.decode(String.self, forKey: .status)
        roles = try c.decodeIfPresent([String].self, forKey: .roles) ?? []
        primaryBranch = try c.decodeIfPresent(BranchRef.self, forKey: .primaryBranch)
        faceEnrolled = try c.decodeIfPresent(Bool.self, forKey: .faceEnrolled) ?? false
        lastLoginAt = try c.decodeIfPresent(String.self, forKey: .lastLoginAt)
    }
}

struct WorkerPage: Codable, Sendable, Hashable {
    var items: [WorkerSummary] = []; var nextCursor: String? = nil; var seats: SeatUsage = SeatUsage()
    enum CodingKeys: String, CodingKey { case items, nextCursor, seats }
    init(items: [WorkerSummary] = [], nextCursor: String? = nil, seats: SeatUsage = SeatUsage()) { self.items = items; self.nextCursor = nextCursor; self.seats = seats }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([WorkerSummary].self, forKey: .items) ?? []
        nextCursor = try c.decodeIfPresent(String.self, forKey: .nextCursor)
        seats = try c.decodeIfPresent(SeatUsage.self, forKey: .seats) ?? SeatUsage()
    }
}

struct Shift: Codable, Sendable, Hashable { var weekday: Int; var start: String; var end: String; var validFrom: String? = nil }
struct EmergencyContact: Codable, Sendable, Hashable { var name: String; var phone: String; var relation: String? = nil }
struct WorkerConfidential: Codable, Sendable, Hashable { var nationalId: String? = nil; var payBase: Double? = nil; var payHourly: Double? = nil; var commissionPct: Double? = nil }

struct WorkerBranch: Codable, Sendable, Hashable, Identifiable {
    var id: String; var name: String; var isPrimary: Bool = false
    enum CodingKeys: String, CodingKey { case id, name, isPrimary }
    init(id: String, name: String, isPrimary: Bool = false) { self.id = id; self.name = name; self.isPrimary = isPrimary }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        isPrimary = try c.decodeIfPresent(Bool.self, forKey: .isPrimary) ?? false
    }
}

struct WorkerDetail: Codable, Sendable, Hashable, Identifiable {
    var id: String; var username: String; var employeeCode: String = ""; var fullNameEn: String; var fullNameAr: String? = nil
    var jobTitle: String? = nil; var status: String = "active"; var roles: [String] = []; var primaryBranch: BranchRef? = nil
    var faceEnrolled: Bool = false; var lastLoginAt: String? = nil; var version: Int = 0; var mustChangePassword: Bool = false
    var locale: String = "ar"; var phone: String? = nil; var whatsapp: String? = nil; var emergencyContact: EmergencyContact? = nil
    var employmentType: String = "full_time"; var hireDate: String? = nil; var endDate: String? = nil; var deactivationReason: String? = nil
    var assignedHoursPerDay: Double = 8.0; var branches: [WorkerBranch] = []; var schedule: [Shift] = []
    var confidential: WorkerConfidential? = nil; var hasWorkerProfile: Bool = true

    enum CodingKeys: String, CodingKey {
        case id, username, employeeCode, fullNameEn, fullNameAr, jobTitle, status, roles, primaryBranch, faceEnrolled, lastLoginAt, version, mustChangePassword, locale, phone, whatsapp, emergencyContact, employmentType, hireDate, endDate, deactivationReason, assignedHoursPerDay, branches, schedule, confidential, hasWorkerProfile
    }
    init(id: String, username: String, employeeCode: String = "", fullNameEn: String, fullNameAr: String? = nil, jobTitle: String? = nil, status: String = "active", roles: [String] = [], primaryBranch: BranchRef? = nil, faceEnrolled: Bool = false, lastLoginAt: String? = nil, version: Int = 0, mustChangePassword: Bool = false, locale: String = "ar", phone: String? = nil, whatsapp: String? = nil, emergencyContact: EmergencyContact? = nil, employmentType: String = "full_time", hireDate: String? = nil, endDate: String? = nil, deactivationReason: String? = nil, assignedHoursPerDay: Double = 8.0, branches: [WorkerBranch] = [], schedule: [Shift] = [], confidential: WorkerConfidential? = nil, hasWorkerProfile: Bool = true) {
        self.id = id; self.username = username; self.employeeCode = employeeCode; self.fullNameEn = fullNameEn; self.fullNameAr = fullNameAr
        self.jobTitle = jobTitle; self.status = status; self.roles = roles; self.primaryBranch = primaryBranch; self.faceEnrolled = faceEnrolled
        self.lastLoginAt = lastLoginAt; self.version = version; self.mustChangePassword = mustChangePassword; self.locale = locale
        self.phone = phone; self.whatsapp = whatsapp; self.emergencyContact = emergencyContact; self.employmentType = employmentType
        self.hireDate = hireDate; self.endDate = endDate; self.deactivationReason = deactivationReason; self.assignedHoursPerDay = assignedHoursPerDay
        self.branches = branches; self.schedule = schedule; self.confidential = confidential; self.hasWorkerProfile = hasWorkerProfile
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        username = try c.decode(String.self, forKey: .username)
        employeeCode = try c.decodeIfPresent(String.self, forKey: .employeeCode) ?? ""
        fullNameEn = try c.decode(String.self, forKey: .fullNameEn)
        fullNameAr = try c.decodeIfPresent(String.self, forKey: .fullNameAr)
        jobTitle = try c.decodeIfPresent(String.self, forKey: .jobTitle)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "active"
        roles = try c.decodeIfPresent([String].self, forKey: .roles) ?? []
        primaryBranch = try c.decodeIfPresent(BranchRef.self, forKey: .primaryBranch)
        faceEnrolled = try c.decodeIfPresent(Bool.self, forKey: .faceEnrolled) ?? false
        lastLoginAt = try c.decodeIfPresent(String.self, forKey: .lastLoginAt)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        mustChangePassword = try c.decodeIfPresent(Bool.self, forKey: .mustChangePassword) ?? false
        locale = try c.decodeIfPresent(String.self, forKey: .locale) ?? "ar"
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        whatsapp = try c.decodeIfPresent(String.self, forKey: .whatsapp)
        emergencyContact = try c.decodeIfPresent(EmergencyContact.self, forKey: .emergencyContact)
        employmentType = try c.decodeIfPresent(String.self, forKey: .employmentType) ?? "full_time"
        hireDate = try c.decodeIfPresent(String.self, forKey: .hireDate)
        endDate = try c.decodeIfPresent(String.self, forKey: .endDate)
        deactivationReason = try c.decodeIfPresent(String.self, forKey: .deactivationReason)
        assignedHoursPerDay = try c.decodeIfPresent(Double.self, forKey: .assignedHoursPerDay) ?? 8.0
        branches = try c.decodeIfPresent([WorkerBranch].self, forKey: .branches) ?? []
        schedule = try c.decodeIfPresent([Shift].self, forKey: .schedule) ?? []
        confidential = try c.decodeIfPresent(WorkerConfidential.self, forKey: .confidential)
        hasWorkerProfile = try c.decodeIfPresent(Bool.self, forKey: .hasWorkerProfile) ?? true
    }
}

struct WorkerCreateRequest: Codable, Sendable, Hashable {
    var fullNameEn: String; var fullNameAr: String? = nil; var phone: String; var nationalId: String? = nil
    var jobTitle: String? = nil; var employmentType: String? = nil; var hireDate: String? = nil
    var branchIds: [String]; var primaryBranchId: String; var role: String = "worker"; var username: String? = nil; var schedule: [Shift]? = nil
}

struct WorkerCreated: Codable, Sendable, Hashable {
    var worker: WorkerDetail; var temporaryPassword: String; var seats: SeatUsage = SeatUsage()
    enum CodingKeys: String, CodingKey { case worker, temporaryPassword, seats }
    init(worker: WorkerDetail, temporaryPassword: String, seats: SeatUsage = SeatUsage()) { self.worker = worker; self.temporaryPassword = temporaryPassword; self.seats = seats }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        worker = try c.decode(WorkerDetail.self, forKey: .worker)
        temporaryPassword = try c.decode(String.self, forKey: .temporaryPassword)
        seats = try c.decodeIfPresent(SeatUsage.self, forKey: .seats) ?? SeatUsage()
    }
}

struct WorkerPatchRequest: Codable, Sendable, Hashable {
    var fullNameEn: String? = nil; var fullNameAr: String? = nil; var phone: String? = nil; var jobTitle: String? = nil; var employmentType: String? = nil
}

struct UsernameSuggestion: Codable, Sendable, Hashable { var username: String }
struct TemporaryPassword: Codable, Sendable, Hashable { var temporaryPassword: String }
struct ReasonRequest: Codable, Sendable, Hashable { var reason: String? = nil }
struct Reassign: Codable, Sendable, Hashable { var itemId: String; var toWorkerId: String }
struct DeactivateRequest: Codable, Sendable, Hashable { var endDate: String; var reason: String; var reassign: [Reassign] = [] }

struct WorkerDevice: Codable, Sendable, Hashable, Identifiable {
    var id: String { deviceId }
    var deviceId: String; var platform: String; var model: String? = nil; var appVersion: String? = nil
    var signedIn: Bool = false; var revoked: Bool = false; var lastSeen: String? = nil
    enum CodingKeys: String, CodingKey { case deviceId, platform, model, appVersion, signedIn, revoked, lastSeen }
    init(deviceId: String, platform: String, model: String? = nil, appVersion: String? = nil, signedIn: Bool = false, revoked: Bool = false, lastSeen: String? = nil) {
        self.deviceId = deviceId; self.platform = platform; self.model = model; self.appVersion = appVersion; self.signedIn = signedIn; self.revoked = revoked; self.lastSeen = lastSeen
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        deviceId = try c.decode(String.self, forKey: .deviceId)
        platform = try c.decode(String.self, forKey: .platform)
        model = try c.decodeIfPresent(String.self, forKey: .model)
        appVersion = try c.decodeIfPresent(String.self, forKey: .appVersion)
        signedIn = try c.decodeIfPresent(Bool.self, forKey: .signedIn) ?? false
        revoked = try c.decodeIfPresent(Bool.self, forKey: .revoked) ?? false
        lastSeen = try c.decodeIfPresent(String.self, forKey: .lastSeen)
    }
}

struct SignedOutResponse: Codable, Sendable, Hashable {
    var signedOut: Bool = true
    enum CodingKeys: String, CodingKey { case signedOut }
    init(signedOut: Bool = true) { self.signedOut = signedOut }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        signedOut = try c.decodeIfPresent(Bool.self, forKey: .signedOut) ?? true
    }
}

/* --------------------------------------------------------------------------------- face (W4) */

struct FaceStatus: Codable, Sendable, Hashable {
    var enrolled: Bool = false; var enrolledAt: String? = nil; var engine: String? = nil; var modelVersion: String? = nil
    var quality: Double? = nil; var frames: Int? = nil; var consentTextVersion: String? = nil
    enum CodingKeys: String, CodingKey { case enrolled, enrolledAt, engine, modelVersion, quality, frames, consentTextVersion }
    init(enrolled: Bool = false, enrolledAt: String? = nil, engine: String? = nil, modelVersion: String? = nil, quality: Double? = nil, frames: Int? = nil, consentTextVersion: String? = nil) {
        self.enrolled = enrolled; self.enrolledAt = enrolledAt; self.engine = engine; self.modelVersion = modelVersion; self.quality = quality; self.frames = frames; self.consentTextVersion = consentTextVersion
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enrolled = try c.decodeIfPresent(Bool.self, forKey: .enrolled) ?? false
        enrolledAt = try c.decodeIfPresent(String.self, forKey: .enrolledAt)
        engine = try c.decodeIfPresent(String.self, forKey: .engine)
        modelVersion = try c.decodeIfPresent(String.self, forKey: .modelVersion)
        quality = try c.decodeIfPresent(Double.self, forKey: .quality)
        frames = try c.decodeIfPresent(Int.self, forKey: .frames)
        consentTextVersion = try c.decodeIfPresent(String.self, forKey: .consentTextVersion)
    }
}

struct FaceFrame: Codable, Sendable, Hashable { var embedding: [Float]; var quality: Double; var liveness: Double }
struct FaceConsent: Codable, Sendable, Hashable { var accepted: Bool = true; var textVersion: String; var method: String = "in_app_signature" }
struct FaceEnrolRequest: Codable, Sendable, Hashable { var engine: String; var frames: [FaceFrame]; var consent: FaceConsent }
struct MyProfilePatch: Codable, Sendable, Hashable { var phone: String? = nil; var emergencyContact: EmergencyContact? = nil; var locale: String? = nil }
