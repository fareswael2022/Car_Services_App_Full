import Foundation

/* Phase 8 - notifications (S5), settings (S6), plan (S7), support access (S9), activity log (26), roles (S12), tax (21). */

struct AppNotification: Codable, Sendable, Hashable, Identifiable {
    var id: String; var kind: String; var titleEn: String; var titleAr: String
    var data: [String: String] = [:]; var createdAt: String; var readAt: String? = nil
    enum CodingKeys: String, CodingKey { case id, kind, titleEn, titleAr, data, createdAt, readAt }
    init(id: String, kind: String, titleEn: String, titleAr: String, data: [String: String] = [:], createdAt: String, readAt: String? = nil) {
        self.id = id; self.kind = kind; self.titleEn = titleEn; self.titleAr = titleAr; self.data = data; self.createdAt = createdAt; self.readAt = readAt
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(String.self, forKey: .kind)
        titleEn = try c.decode(String.self, forKey: .titleEn)
        titleAr = try c.decode(String.self, forKey: .titleAr)
        data = try c.decodeIfPresent([String: String].self, forKey: .data) ?? [:]
        createdAt = try c.decode(String.self, forKey: .createdAt)
        readAt = try c.decodeIfPresent(String.self, forKey: .readAt)
    }
}

struct NotificationPage: Codable, Sendable, Hashable {
    var unread: Int = 0; var items: [AppNotification] = []; var nextCursor: String? = nil
    enum CodingKeys: String, CodingKey { case unread, items, nextCursor }
    init(unread: Int = 0, items: [AppNotification] = [], nextCursor: String? = nil) { self.unread = unread; self.items = items; self.nextCursor = nextCursor }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        unread = try c.decodeIfPresent(Int.self, forKey: .unread) ?? 0
        items = try c.decodeIfPresent([AppNotification].self, forKey: .items) ?? []
        nextCursor = try c.decodeIfPresent(String.self, forKey: .nextCursor)
    }
}

struct UnreadCount: Codable, Sendable, Hashable {
    var unread: Int = 0
    enum CodingKeys: String, CodingKey { case unread }
    init(unread: Int = 0) { self.unread = unread }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        unread = try c.decodeIfPresent(Int.self, forKey: .unread) ?? 0
    }
}

struct ReadRequest: Codable, Sendable, Hashable { var ids: [String]? = nil; var all: Bool? = nil }

struct Marked: Codable, Sendable, Hashable {
    var marked: Int = 0
    enum CodingKeys: String, CodingKey { case marked }
    init(marked: Int = 0) { self.marked = marked }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        marked = try c.decodeIfPresent(Int.self, forKey: .marked) ?? 0
    }
}

struct PushTokenRequest: Codable, Sendable, Hashable { var platform: String; var token: String }

struct NotifyPrefs: Codable, Sendable, Hashable {
    var orderReady: Bool = true; var lateCheckIn: Bool = true; var refunds: Bool = true; var drawerReminder: Bool = true
    enum CodingKeys: String, CodingKey { case orderReady, lateCheckIn, refunds, drawerReminder }
    init(orderReady: Bool = true, lateCheckIn: Bool = true, refunds: Bool = true, drawerReminder: Bool = true) {
        self.orderReady = orderReady; self.lateCheckIn = lateCheckIn; self.refunds = refunds; self.drawerReminder = drawerReminder
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        orderReady = try c.decodeIfPresent(Bool.self, forKey: .orderReady) ?? true
        lateCheckIn = try c.decodeIfPresent(Bool.self, forKey: .lateCheckIn) ?? true
        refunds = try c.decodeIfPresent(Bool.self, forKey: .refunds) ?? true
        drawerReminder = try c.decodeIfPresent(Bool.self, forKey: .drawerReminder) ?? true
    }
}

struct Configured: Codable, Sendable, Hashable {
    var configured: Bool = false
    enum CodingKeys: String, CodingKey { case configured }
    init(configured: Bool = false) { self.configured = configured }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
    }
}

struct KnetMode: Codable, Sendable, Hashable {
    var mode: String = "manual_reference"
    enum CodingKeys: String, CodingKey { case mode }
    init(mode: String = "manual_reference") { self.mode = mode }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? "manual_reference"
    }
}

struct PushFlags: Codable, Sendable, Hashable {
    var android: Bool = false; var ios: Bool = false
    enum CodingKeys: String, CodingKey { case android, ios }
    init(android: Bool = false, ios: Bool = false) { self.android = android; self.ios = ios }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        android = try c.decodeIfPresent(Bool.self, forKey: .android) ?? false
        ios = try c.decodeIfPresent(Bool.self, forKey: .ios) ?? false
    }
}

struct StationSettings: Codable, Sendable, Hashable {
    var receiptLogo: Bool = true; var askRating: Bool = false; var notify: NotifyPrefs = NotifyPrefs()
    var version: Int = 0; var whatsapp: Configured = Configured(); var knet: KnetMode = KnetMode(); var push: PushFlags = PushFlags()
    enum CodingKeys: String, CodingKey { case receiptLogo, askRating, notify, version, whatsapp, knet, push }
    init(receiptLogo: Bool = true, askRating: Bool = false, notify: NotifyPrefs = NotifyPrefs(), version: Int = 0, whatsapp: Configured = Configured(), knet: KnetMode = KnetMode(), push: PushFlags = PushFlags()) {
        self.receiptLogo = receiptLogo; self.askRating = askRating; self.notify = notify; self.version = version; self.whatsapp = whatsapp; self.knet = knet; self.push = push
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        receiptLogo = try c.decodeIfPresent(Bool.self, forKey: .receiptLogo) ?? true
        askRating = try c.decodeIfPresent(Bool.self, forKey: .askRating) ?? false
        notify = try c.decodeIfPresent(NotifyPrefs.self, forKey: .notify) ?? NotifyPrefs()
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 0
        whatsapp = try c.decodeIfPresent(Configured.self, forKey: .whatsapp) ?? Configured()
        knet = try c.decodeIfPresent(KnetMode.self, forKey: .knet) ?? KnetMode()
        push = try c.decodeIfPresent(PushFlags.self, forKey: .push) ?? PushFlags()
    }
}

struct SettingsPatch: Codable, Sendable, Hashable {
    var receiptLogo: Bool? = nil; var askRating: Bool? = nil; var notify: NotifyPrefs? = nil; var version: Int? = nil
}

struct PlanInfo: Codable, Sendable, Hashable {
    var code: String; var name: String; var priceMonthly: Double = 0; var currency: String = "KWD"
    enum CodingKeys: String, CodingKey { case code, name, priceMonthly, currency }
    init(code: String, name: String, priceMonthly: Double = 0, currency: String = "KWD") {
        self.code = code; self.name = name; self.priceMonthly = priceMonthly; self.currency = currency
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = try c.decode(String.self, forKey: .code)
        name = try c.decode(String.self, forKey: .name)
        priceMonthly = try c.decodeIfPresent(Double.self, forKey: .priceMonthly) ?? 0
        currency = try c.decodeIfPresent(String.self, forKey: .currency) ?? "KWD"
    }
}

struct UsageCount: Codable, Sendable, Hashable {
    var used: Int = 0; var limit: Int? = nil
    enum CodingKeys: String, CodingKey { case used, limit }
    init(used: Int = 0, limit: Int? = nil) { self.used = used; self.limit = limit }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        used = try c.decodeIfPresent(Int.self, forKey: .used) ?? 0
        limit = try c.decodeIfPresent(Int.self, forKey: .limit)
    }
}

struct PlanUsage: Codable, Sendable, Hashable {
    var workers: UsageCount = UsageCount(); var branches: UsageCount = UsageCount(); var plateScansThisMonth: UsageCount = UsageCount()
    enum CodingKeys: String, CodingKey { case workers, branches, plateScansThisMonth }
    init(workers: UsageCount = UsageCount(), branches: UsageCount = UsageCount(), plateScansThisMonth: UsageCount = UsageCount()) {
        self.workers = workers; self.branches = branches; self.plateScansThisMonth = plateScansThisMonth
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        workers = try c.decodeIfPresent(UsageCount.self, forKey: .workers) ?? UsageCount()
        branches = try c.decodeIfPresent(UsageCount.self, forKey: .branches) ?? UsageCount()
        plateScansThisMonth = try c.decodeIfPresent(UsageCount.self, forKey: .plateScansThisMonth) ?? UsageCount()
    }
}

struct StationPlan: Codable, Sendable, Hashable {
    var plan: PlanInfo; var status: String = "active"; var customRoles: Bool = false; var usage: PlanUsage = PlanUsage()
    enum CodingKeys: String, CodingKey { case plan, status, customRoles, usage }
    init(plan: PlanInfo, status: String = "active", customRoles: Bool = false, usage: PlanUsage = PlanUsage()) {
        self.plan = plan; self.status = status; self.customRoles = customRoles; self.usage = usage
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        plan = try c.decode(PlanInfo.self, forKey: .plan)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "active"
        customRoles = try c.decodeIfPresent(Bool.self, forKey: .customRoles) ?? false
        usage = try c.decodeIfPresent(PlanUsage.self, forKey: .usage) ?? PlanUsage()
    }
}

struct SupportGrant: Codable, Sendable, Hashable, Identifiable {
    var id: String; var grantedAt: String; var expiresAt: String; var readOnly: Bool = true
    var includeMoney: Bool = false; var revokedAt: String? = nil; var grantedBy: String? = nil
    enum CodingKeys: String, CodingKey { case id, grantedAt, expiresAt, readOnly, includeMoney, revokedAt, grantedBy }
    init(id: String, grantedAt: String, expiresAt: String, readOnly: Bool = true, includeMoney: Bool = false, revokedAt: String? = nil, grantedBy: String? = nil) {
        self.id = id; self.grantedAt = grantedAt; self.expiresAt = expiresAt; self.readOnly = readOnly
        self.includeMoney = includeMoney; self.revokedAt = revokedAt; self.grantedBy = grantedBy
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        grantedAt = try c.decode(String.self, forKey: .grantedAt)
        expiresAt = try c.decode(String.self, forKey: .expiresAt)
        readOnly = try c.decodeIfPresent(Bool.self, forKey: .readOnly) ?? true
        includeMoney = try c.decodeIfPresent(Bool.self, forKey: .includeMoney) ?? false
        revokedAt = try c.decodeIfPresent(String.self, forKey: .revokedAt)
        grantedBy = try c.decodeIfPresent(String.self, forKey: .grantedBy)
    }
}

struct SupportAccess: Codable, Sendable, Hashable {
    var active: SupportGrant? = nil; var history: [SupportGrant] = []
    enum CodingKeys: String, CodingKey { case active, history }
    init(active: SupportGrant? = nil, history: [SupportGrant] = []) { self.active = active; self.history = history }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        active = try c.decodeIfPresent(SupportGrant.self, forKey: .active)
        history = try c.decodeIfPresent([SupportGrant].self, forKey: .history) ?? []
    }
}

struct SupportGrantRequest: Codable, Sendable, Hashable { var minutes: Int; var readOnly: Bool; var includeMoney: Bool }

struct AuditEntry: Codable, Sendable, Hashable, Identifiable {
    var id: Int64 { seq }
    var seq: Int64; var actorKind: String? = nil; var actorName: String? = nil; var action: String
    var targetType: String? = nil; var targetId: String? = nil; var details: [String: JSONValue]? = nil; var at: String
}

struct AuditPage: Codable, Sendable, Hashable {
    var items: [AuditEntry] = []; var nextBeforeSeq: Int64? = nil
    enum CodingKeys: String, CodingKey { case items, nextBeforeSeq }
    init(items: [AuditEntry] = [], nextBeforeSeq: Int64? = nil) { self.items = items; self.nextBeforeSeq = nextBeforeSeq }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([AuditEntry].self, forKey: .items) ?? []
        nextBeforeSeq = try c.decodeIfPresent(Int64.self, forKey: .nextBeforeSeq)
    }
}

struct StationRole: Codable, Sendable, Hashable, Identifiable {
    var id: String; var name: String; var isSystem: Bool = false; var description: String? = nil; var permissions: [String] = []; var users: Int = 0
    enum CodingKeys: String, CodingKey { case id, name, isSystem, description, permissions, users }
    init(id: String, name: String, isSystem: Bool = false, description: String? = nil, permissions: [String] = [], users: Int = 0) {
        self.id = id; self.name = name; self.isSystem = isSystem; self.description = description; self.permissions = permissions; self.users = users
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        isSystem = try c.decodeIfPresent(Bool.self, forKey: .isSystem) ?? false
        description = try c.decodeIfPresent(String.self, forKey: .description)
        permissions = try c.decodeIfPresent([String].self, forKey: .permissions) ?? []
        users = try c.decodeIfPresent(Int.self, forKey: .users) ?? 0
    }
}

struct PermissionDef: Codable, Sendable, Hashable, Identifiable { var id: String { code }; var code: String; var description: String }
struct RoleCreateRequest: Codable, Sendable, Hashable { var name: String; var permissions: [String]; var description: String? = nil }
struct RolePermissionsRequest: Codable, Sendable, Hashable { var permissions: [String] }
struct UserRolesRequest: Codable, Sendable, Hashable { var roleIds: [String] }

struct TaxRate: Codable, Sendable, Hashable, Identifiable {
    var id: String { taxCode + effectiveFrom }
    var taxCode: String; var ratePct: Double; var effectiveFrom: String; var effectiveTo: String? = nil
}

struct TaxRateRequest: Codable, Sendable, Hashable { var ratePct: Double }
struct WorkerBranchesRequest: Codable, Sendable, Hashable { var branchIds: [String]; var primaryBranchId: String }
