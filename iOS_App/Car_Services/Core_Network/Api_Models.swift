import Foundation

// DTOs mirroring Android Core_Network/Api_Models.kt (and Api_Contract/Open_Api.yaml).

struct EmptyResponse: Codable, Sendable, Hashable {}

struct HealthResponse: Codable, Sendable, Hashable {
    var status: String
    var db: String
    var time: String? = nil
}

struct BindRequest: Codable, Sendable, Hashable {
    var stationCode: String
    var platform: String = "ios"
    var model: String? = nil
    var osVersion: String? = nil
    var appVersion: String? = nil

    init(stationCode: String, platform: String = "ios", model: String? = nil, osVersion: String? = nil, appVersion: String? = nil) {
        self.stationCode = stationCode; self.platform = platform; self.model = model; self.osVersion = osVersion; self.appVersion = appVersion
    }
}

struct BindResponse: Codable, Sendable, Hashable {
    var deviceId: String
    var stationCode: String
    var stationName: String
    var defaultLocale: String
}

struct LoginRequest: Codable, Sendable, Hashable {
    var stationCode: String
    var deviceId: String
    var username: String
    var password: String
}

struct SetupNeeds: Codable, Sendable, Hashable {
    var password: Bool = false
    var mfa: Bool = false

    enum CodingKeys: String, CodingKey { case password, mfa }
    init(password: Bool = false, mfa: Bool = false) { self.password = password; self.mfa = mfa }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        password = try c.decodeIfPresent(Bool.self, forKey: .password) ?? false
        mfa = try c.decodeIfPresent(Bool.self, forKey: .mfa) ?? false
    }
}

struct MeResponse: Codable, Sendable, Hashable {
    var id: String
    var username: String
    var displayName: String
    var roles: [String] = []
    var permissions: [String] = []
    var stationName: String
    var locale: String = "en"

    enum CodingKeys: String, CodingKey { case id, username, displayName, roles, permissions, stationName, locale }
    init(id: String, username: String, displayName: String, roles: [String] = [], permissions: [String] = [], stationName: String, locale: String = "en") {
        self.id = id; self.username = username; self.displayName = displayName; self.roles = roles; self.permissions = permissions; self.stationName = stationName; self.locale = locale
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        username = try c.decode(String.self, forKey: .username)
        displayName = try c.decode(String.self, forKey: .displayName)
        roles = try c.decodeIfPresent([String].self, forKey: .roles) ?? []
        permissions = try c.decodeIfPresent([String].self, forKey: .permissions) ?? []
        stationName = try c.decode(String.self, forKey: .stationName)
        locale = try c.decodeIfPresent(String.self, forKey: .locale) ?? "en"
    }
}

struct LoginResponse: Codable, Sendable, Hashable {
    var accessToken: String? = nil
    var refreshToken: String? = nil
    var expiresIn: Int = 0
    var mustChangePassword: Bool = false
    var mfaRequired: Bool = false
    var mfaToken: String? = nil
    var setup: SetupNeeds? = nil
    var recoveryCodeUsed: Bool = false
    var user: MeResponse

    enum CodingKeys: String, CodingKey { case accessToken, refreshToken, expiresIn, mustChangePassword, mfaRequired, mfaToken, setup, recoveryCodeUsed, user }
    init(accessToken: String? = nil, refreshToken: String? = nil, expiresIn: Int = 0, mustChangePassword: Bool = false, mfaRequired: Bool = false, mfaToken: String? = nil, setup: SetupNeeds? = nil, recoveryCodeUsed: Bool = false, user: MeResponse) {
        self.accessToken = accessToken; self.refreshToken = refreshToken; self.expiresIn = expiresIn; self.mustChangePassword = mustChangePassword
        self.mfaRequired = mfaRequired; self.mfaToken = mfaToken; self.setup = setup; self.recoveryCodeUsed = recoveryCodeUsed; self.user = user
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try c.decodeIfPresent(String.self, forKey: .accessToken)
        refreshToken = try c.decodeIfPresent(String.self, forKey: .refreshToken)
        expiresIn = try c.decodeIfPresent(Int.self, forKey: .expiresIn) ?? 0
        mustChangePassword = try c.decodeIfPresent(Bool.self, forKey: .mustChangePassword) ?? false
        mfaRequired = try c.decodeIfPresent(Bool.self, forKey: .mfaRequired) ?? false
        mfaToken = try c.decodeIfPresent(String.self, forKey: .mfaToken)
        setup = try c.decodeIfPresent(SetupNeeds.self, forKey: .setup)
        recoveryCodeUsed = try c.decodeIfPresent(Bool.self, forKey: .recoveryCodeUsed) ?? false
        user = try c.decode(MeResponse.self, forKey: .user)
    }
}

struct SessionResponse: Codable, Sendable, Hashable {
    var accessToken: String
    var refreshToken: String? = nil
    var expiresIn: Int = 0
    var setup: SetupNeeds? = nil
    var recoveryCodes: [String] = []

    enum CodingKeys: String, CodingKey { case accessToken, refreshToken, expiresIn, setup, recoveryCodes }
    init(accessToken: String, refreshToken: String? = nil, expiresIn: Int = 0, setup: SetupNeeds? = nil, recoveryCodes: [String] = []) {
        self.accessToken = accessToken; self.refreshToken = refreshToken; self.expiresIn = expiresIn; self.setup = setup; self.recoveryCodes = recoveryCodes
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try c.decode(String.self, forKey: .accessToken)
        refreshToken = try c.decodeIfPresent(String.self, forKey: .refreshToken)
        expiresIn = try c.decodeIfPresent(Int.self, forKey: .expiresIn) ?? 0
        setup = try c.decodeIfPresent(SetupNeeds.self, forKey: .setup)
        recoveryCodes = try c.decodeIfPresent([String].self, forKey: .recoveryCodes) ?? []
    }
}

struct MfaVerifyRequest: Codable, Sendable, Hashable { var mfaToken: String; var code: String }
struct PasswordChangeRequest: Codable, Sendable, Hashable { var currentPassword: String; var newPassword: String }
struct MfaSetupResponse: Codable, Sendable, Hashable { var secret: String; var otpauthUri: String }
struct MfaEnableRequest: Codable, Sendable, Hashable { var code: String }
struct RefreshRequest: Codable, Sendable, Hashable { var refreshToken: String }
struct TokenPair: Codable, Sendable, Hashable { var accessToken: String; var refreshToken: String; var expiresIn: Int }

/* ------------------------------------------------------------------------- attendance (phase 6) */

struct ChallengeRequest: Codable, Sendable, Hashable { var kind: String }

struct AttendanceChallenge: Codable, Sendable, Hashable {
    var challengeId: String; var nonce: String; var kind: String; var direction: String; var expiresAt: String
}

struct CheckLocation: Codable, Sendable, Hashable {
    var lat: Double; var lng: Double; var accuracyM: Double; var mock: Bool
}

struct CheckIntegrity: Codable, Sendable, Hashable {
    var rooted: Bool? = nil; var verdict: String? = nil
}

struct CheckMeta: Codable, Sendable, Hashable {
    var challengeId: String; var nonce: String; var location: CheckLocation; var integrity: CheckIntegrity? = nil
}

struct AttendanceRecord: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var userId: String
    var branchId: String? = nil
    var workDate: String? = nil
    var checkInAt: String? = nil
    var checkOutAt: String? = nil
    var methodIn: String? = nil
    var methodOut: String? = nil
    var scheduledStart: String? = nil
    var scheduledEnd: String? = nil
    var lateMinutes: Int = 0
    var earlyMinutes: Int = 0
    var minutesWorked: Int? = nil
    var status: String = "open"

    enum CodingKeys: String, CodingKey { case id, userId, branchId, workDate, checkInAt, checkOutAt, methodIn, methodOut, scheduledStart, scheduledEnd, lateMinutes, earlyMinutes, minutesWorked, status }
    init(id: String, userId: String, branchId: String? = nil, workDate: String? = nil, checkInAt: String? = nil, checkOutAt: String? = nil, methodIn: String? = nil, methodOut: String? = nil, scheduledStart: String? = nil, scheduledEnd: String? = nil, lateMinutes: Int = 0, earlyMinutes: Int = 0, minutesWorked: Int? = nil, status: String = "open") {
        self.id = id; self.userId = userId; self.branchId = branchId; self.workDate = workDate; self.checkInAt = checkInAt; self.checkOutAt = checkOutAt
        self.methodIn = methodIn; self.methodOut = methodOut; self.scheduledStart = scheduledStart; self.scheduledEnd = scheduledEnd
        self.lateMinutes = lateMinutes; self.earlyMinutes = earlyMinutes; self.minutesWorked = minutesWorked; self.status = status
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        userId = try c.decode(String.self, forKey: .userId)
        branchId = try c.decodeIfPresent(String.self, forKey: .branchId)
        workDate = try c.decodeIfPresent(String.self, forKey: .workDate)
        checkInAt = try c.decodeIfPresent(String.self, forKey: .checkInAt)
        checkOutAt = try c.decodeIfPresent(String.self, forKey: .checkOutAt)
        methodIn = try c.decodeIfPresent(String.self, forKey: .methodIn)
        methodOut = try c.decodeIfPresent(String.self, forKey: .methodOut)
        scheduledStart = try c.decodeIfPresent(String.self, forKey: .scheduledStart)
        scheduledEnd = try c.decodeIfPresent(String.self, forKey: .scheduledEnd)
        lateMinutes = try c.decodeIfPresent(Int.self, forKey: .lateMinutes) ?? 0
        earlyMinutes = try c.decodeIfPresent(Int.self, forKey: .earlyMinutes) ?? 0
        minutesWorked = try c.decodeIfPresent(Int.self, forKey: .minutesWorked)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "open"
    }
}

struct CheckPlace: Codable, Sendable, Hashable {
    var inside: Bool = false; var branchId: String? = nil; var branchName: String? = nil; var distanceM: Int? = nil
    enum CodingKeys: String, CodingKey { case inside, branchId, branchName, distanceM }
    init(inside: Bool = false, branchId: String? = nil, branchName: String? = nil, distanceM: Int? = nil) {
        self.inside = inside; self.branchId = branchId; self.branchName = branchName; self.distanceM = distanceM
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        inside = try c.decodeIfPresent(Bool.self, forKey: .inside) ?? false
        branchId = try c.decodeIfPresent(String.self, forKey: .branchId)
        branchName = try c.decodeIfPresent(String.self, forKey: .branchName)
        distanceM = try c.decodeIfPresent(Int.self, forKey: .distanceM)
    }
}

struct CheckSteps: Codable, Sendable, Hashable {
    var integrity: String? = nil; var location: CheckPlace? = nil; var challenge: Bool? = nil; var liveness: String? = nil; var faceMatched: Bool? = nil
}

struct CheckModels: Codable, Sendable, Hashable {
    var face: String; var liveness: String; var livenessReleaseReady: Bool = false
    enum CodingKeys: String, CodingKey { case face, liveness, livenessReleaseReady }
    init(face: String, liveness: String, livenessReleaseReady: Bool = false) {
        self.face = face; self.liveness = liveness; self.livenessReleaseReady = livenessReleaseReady
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        face = try c.decode(String.self, forKey: .face)
        liveness = try c.decode(String.self, forKey: .liveness)
        livenessReleaseReady = try c.decodeIfPresent(Bool.self, forKey: .livenessReleaseReady) ?? false
    }
}

struct CheckResult: Codable, Sendable, Hashable {
    var result: String; var reason: String? = nil; var message: String? = nil; var attemptId: String? = nil
    var record: AttendanceRecord? = nil; var checks: CheckSteps? = nil; var models: CheckModels? = nil; var ms: Int? = nil
}

struct AttendanceBranch: Codable, Sendable, Hashable, Identifiable { var id: String; var name: String }

struct AttendanceMe: Codable, Sendable, Hashable {
    var today: String
    var checkedIn: Bool
    var open: AttendanceRecord? = nil
    var faceEnrolled: Bool = false
    var faceReenrolRequired: Bool = false
    var pingMinutes: Int = 10
    var branches: [AttendanceBranch] = []
    var recent: [AttendanceRecord] = []

    enum CodingKeys: String, CodingKey { case today, checkedIn, open, faceEnrolled, faceReenrolRequired, pingMinutes, branches, recent }
    init(today: String, checkedIn: Bool, open: AttendanceRecord? = nil, faceEnrolled: Bool = false, faceReenrolRequired: Bool = false, pingMinutes: Int = 10, branches: [AttendanceBranch] = [], recent: [AttendanceRecord] = []) {
        self.today = today; self.checkedIn = checkedIn; self.open = open; self.faceEnrolled = faceEnrolled
        self.faceReenrolRequired = faceReenrolRequired; self.pingMinutes = pingMinutes; self.branches = branches; self.recent = recent
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        today = try c.decode(String.self, forKey: .today)
        checkedIn = try c.decode(Bool.self, forKey: .checkedIn)
        open = try c.decodeIfPresent(AttendanceRecord.self, forKey: .open)
        faceEnrolled = try c.decodeIfPresent(Bool.self, forKey: .faceEnrolled) ?? false
        faceReenrolRequired = try c.decodeIfPresent(Bool.self, forKey: .faceReenrolRequired) ?? false
        pingMinutes = try c.decodeIfPresent(Int.self, forKey: .pingMinutes) ?? 10
        branches = try c.decodeIfPresent([AttendanceBranch].self, forKey: .branches) ?? []
        recent = try c.decodeIfPresent([AttendanceRecord].self, forKey: .recent) ?? []
    }
}

struct LocationPing: Codable, Sendable, Hashable { var at: String; var lat: Double; var lng: Double; var accuracyM: Double }
struct PingBatch: Codable, Sendable, Hashable { var pings: [LocationPing] }

struct PingResult: Codable, Sendable, Hashable {
    var stored: Int = 0; var insideNow: Bool? = nil; var recordId: String? = nil
    enum CodingKeys: String, CodingKey { case stored, insideNow, recordId }
    init(stored: Int = 0, insideNow: Bool? = nil, recordId: String? = nil) { self.stored = stored; self.insideNow = insideNow; self.recordId = recordId }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        stored = try c.decodeIfPresent(Int.self, forKey: .stored) ?? 0
        insideNow = try c.decodeIfPresent(Bool.self, forKey: .insideNow)
        recordId = try c.decodeIfPresent(String.self, forKey: .recordId)
    }
}

struct BoardShift: Codable, Sendable, Hashable { var start: String; var end: String }

struct BoardWorker: Codable, Sendable, Hashable, Identifiable {
    var id: String { userId }
    var userId: String; var name: String; var employeeCode: String? = nil; var state: String
    var shifts: [BoardShift] = []; var records: [AttendanceRecord] = []; var minutesWorked: Int = 0

    enum CodingKeys: String, CodingKey { case userId, name, employeeCode, state, shifts, records, minutesWorked }
    init(userId: String, name: String, employeeCode: String? = nil, state: String, shifts: [BoardShift] = [], records: [AttendanceRecord] = [], minutesWorked: Int = 0) {
        self.userId = userId; self.name = name; self.employeeCode = employeeCode; self.state = state; self.shifts = shifts; self.records = records; self.minutesWorked = minutesWorked
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        userId = try c.decode(String.self, forKey: .userId)
        name = try c.decode(String.self, forKey: .name)
        employeeCode = try c.decodeIfPresent(String.self, forKey: .employeeCode)
        state = try c.decode(String.self, forKey: .state)
        shifts = try c.decodeIfPresent([BoardShift].self, forKey: .shifts) ?? []
        records = try c.decodeIfPresent([AttendanceRecord].self, forKey: .records) ?? []
        minutesWorked = try c.decodeIfPresent(Int.self, forKey: .minutesWorked) ?? 0
    }
}

struct BoardTotals: Codable, Sendable, Hashable {
    var workers: Int = 0; var `in`: Int = 0; var late: Int = 0; var out: Int = 0; var absent: Int = 0; var notYet: Int = 0; var off: Int = 0
    enum CodingKeys: String, CodingKey { case workers, `in`, late, out, absent, notYet, off }
    init(workers: Int = 0, in inCount: Int = 0, late: Int = 0, out: Int = 0, absent: Int = 0, notYet: Int = 0, off: Int = 0) {
        self.workers = workers; self.`in` = inCount; self.late = late; self.out = out; self.absent = absent; self.notYet = notYet; self.off = off
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        workers = try c.decodeIfPresent(Int.self, forKey: .workers) ?? 0
        `in` = try c.decodeIfPresent(Int.self, forKey: .in) ?? 0
        late = try c.decodeIfPresent(Int.self, forKey: .late) ?? 0
        out = try c.decodeIfPresent(Int.self, forKey: .out) ?? 0
        absent = try c.decodeIfPresent(Int.self, forKey: .absent) ?? 0
        notYet = try c.decodeIfPresent(Int.self, forKey: .notYet) ?? 0
        off = try c.decodeIfPresent(Int.self, forKey: .off) ?? 0
    }
}

struct AttendanceBoard: Codable, Sendable, Hashable { var date: String; var totals: BoardTotals; var workers: [BoardWorker] }
struct ManualAttendanceRequest: Codable, Sendable, Hashable { var userId: String; var kind: String; var reason: String; var branchId: String? = nil }
struct FaceFramesMeta: Codable, Sendable, Hashable { var consent: FaceConsent }
