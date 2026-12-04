import Foundation

/// Swift view of the Core API, 1:1 with Android `Car_Services_Api.kt`.
final class CarServicesApi: @unchecked Sendable {
    let client: ApiClient

    init(client: ApiClient) { self.client = client }

    private func seg(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? s
    }

    /* ------------------------------------------------------------------- health & auth */

    func health() async throws -> HealthResponse { try await client.send("GET", "health") }
    func bind(_ body: BindRequest) async throws -> BindResponse { try await client.send("POST", "devices/bind", body: body) }
    func login(_ body: LoginRequest) async throws -> LoginResponse { try await client.send("POST", "auth/login", body: body) }
    func me() async throws -> MeResponse { try await client.send("GET", "auth/me") }
    func verifyMfa(_ body: MfaVerifyRequest) async throws -> LoginResponse { try await client.send("POST", "auth/mfa/verify", body: body) }
    func refresh(_ body: RefreshRequest) async throws -> TokenPair { try await client.send("POST", "auth/refresh", body: body) }

    func changePassword(bearer: String, _ body: PasswordChangeRequest) async throws -> SessionResponse {
        try await client.send("POST", "auth/password", body: body, headers: ["Authorization": bearer])
    }
    func startMfaSetup(bearer: String) async throws -> MfaSetupResponse {
        try await client.send("POST", "auth/mfa/setup", headers: ["Authorization": bearer])
    }
    func enableMfa(bearer: String, _ body: MfaEnableRequest) async throws -> SessionResponse {
        try await client.send("POST", "auth/mfa/enable", body: body, headers: ["Authorization": bearer])
    }
    func logout() async throws {
        let _: EmptyResponse = try await client.send("POST", "auth/logout")
    }

    /* ---------------------------------------------------------------- S3 station set-up */

    func setup() async throws -> SetupState { try await client.send("GET", "station/setup") }
    func saveStationProfile(_ body: StationProfile, version: String? = nil) async throws -> SetupState {
        try await client.send("PUT", "station/setup/profile", body: body, headers: ["If-Match": version])
    }
    func saveTax(_ body: TaxSettings, version: String? = nil) async throws -> SetupState {
        try await client.send("PUT", "station/setup/tax", body: body, headers: ["If-Match": version])
    }
    func completeSetup() async throws -> SetupState { try await client.send("POST", "station/setup/complete") }
    func usage() async throws -> UsageResponse { try await client.send("GET", "station/usage") }

    /* ------------------------------------------------------------------- S4 branches */

    func branches() async throws -> BranchList { try await client.send("GET", "branches") }
    func createBranch(_ body: BranchCreateRequest) async throws -> Branch { try await client.send("POST", "branches", body: body) }
    func updateBranch(id: String, _ body: BranchPatchRequest, version: String? = nil) async throws -> Branch {
        try await client.send("PATCH", "branches/\(seg(id))", body: body, headers: ["If-Match": version])
    }
    func setGeofence(id: String, _ body: Geofence, version: String? = nil) async throws -> Branch {
        try await client.send("PUT", "branches/\(seg(id))/geofence", body: body, headers: ["If-Match": version])
    }

    /* ---------------------------------------------------------------------- workers */

    func workers(q: String? = nil, status: String? = nil, branchId: String? = nil, cursor: String? = nil, limit: Int = 30) async throws -> WorkerPage {
        try await client.send("GET", "workers", query: ["q": q, "status": status, "branchId": branchId, "cursor": cursor, "limit": String(limit)])
    }
    func suggestUsername(name: String) async throws -> UsernameSuggestion {
        try await client.send("GET", "workers/suggest-username", query: ["name": name])
    }
    func createWorker(_ body: WorkerCreateRequest, key: String? = nil) async throws -> WorkerCreated {
        try await client.send("POST", "workers", body: body, headers: ["Idempotency-Key": key])
    }
    func worker(id: String) async throws -> WorkerDetail { try await client.send("GET", "workers/\(seg(id))") }
    func updateWorker(id: String, _ body: WorkerPatchRequest, version: String? = nil) async throws -> WorkerDetail {
        try await client.send("PATCH", "workers/\(seg(id))", body: body, headers: ["If-Match": version])
    }
    func resetWorkerPassword(id: String) async throws -> TemporaryPassword {
        try await client.send("POST", "workers/\(seg(id))/reset-password")
    }
    func suspendWorker(id: String, _ body: ReasonRequest) async throws -> WorkerDetail {
        try await client.send("POST", "workers/\(seg(id))/suspend", body: body)
    }
    func reactivateWorker(id: String) async throws -> WorkerDetail {
        try await client.send("POST", "workers/\(seg(id))/reactivate")
    }
    func deactivateWorker(id: String, _ body: DeactivateRequest) async throws -> WorkerDetail {
        try await client.send("POST", "workers/\(seg(id))/deactivate", body: body)
    }
    func workerDevices(id: String) async throws -> [WorkerDevice] {
        try await client.send("GET", "workers/\(seg(id))/devices")
    }
    func signOutWorkerDevice(id: String, deviceId: String) async throws -> SignedOutResponse {
        try await client.send("DELETE", "workers/\(seg(id))/devices/\(seg(deviceId))")
    }
    func faceStatus(id: String) async throws -> FaceStatus {
        try await client.send("GET", "workers/\(seg(id))/face")
    }
    func enrolFace(id: String, _ body: FaceEnrolRequest) async throws -> FaceStatus {
        try await client.send("POST", "workers/\(seg(id))/face/enrollments", body: body)
    }
    func removeFace(id: String, _ body: ReasonRequest) async throws -> FaceStatus {
        try await client.send("DELETE", "workers/\(seg(id))/face", body: body)
    }

    /* ------------------------------------------------------------------- W7 my profile */

    func myProfile() async throws -> WorkerDetail { try await client.send("GET", "me/profile") }
    func updateMyProfile(_ body: MyProfilePatch) async throws -> WorkerDetail { try await client.send("PATCH", "me/profile", body: body) }

    /* -------------------------------------------------------------- 20 services + prices */

    func services(q: String? = nil, branchId: String? = nil, includeRetired: Bool? = nil) async throws -> [ServiceItem] {
        try await client.send("GET", "services", query: ["q": q, "branchId": branchId, "includeRetired": includeRetired.map { $0 ? "true" : "false" }])
    }
    func createService(_ body: ServiceCreateRequest) async throws -> ServiceItem {
        try await client.send("POST", "services", body: body)
    }
    func setServicePrice(id: String, _ body: PriceRequest) async throws -> ServiceItem {
        try await client.send("PUT", "services/\(seg(id))/price", body: body)
    }
    func servicePrices(id: String) async throws -> [PriceEntry] {
        try await client.send("GET", "services/\(seg(id))/prices")
    }
    func retireService(id: String) async throws -> ServiceItem { try await client.send("POST", "services/\(seg(id))/retire") }
    func unretireService(id: String) async throws -> ServiceItem { try await client.send("POST", "services/\(seg(id))/unretire") }

    /* ----------------------------------------------------------- customers + vehicles */

    func customers(q: String? = nil, limit: Int = 30) async throws -> CustomerSearch {
        try await client.send("GET", "customers", query: ["q": q, "limit": String(limit)])
    }
    func customer(id: String) async throws -> CustomerDetail { try await client.send("GET", "customers/\(seg(id))") }
    func setConsent(id: String, _ body: ConsentRequest) async throws -> CustomerSummary {
        try await client.send("POST", "customers/\(seg(id))/consent", body: body)
    }
    func createVehicle(_ body: VehicleCreateRequest, key: String? = nil) async throws -> Vehicle {
        try await client.send("POST", "vehicles", body: body, headers: ["Idempotency-Key": key])
    }
    func vehicle(id: String) async throws -> Vehicle { try await client.send("GET", "vehicles/\(seg(id))") }
    func vehicleHistory(id: String) async throws -> VehicleHistory { try await client.send("GET", "vehicles/\(seg(id))/history") }
    func partsMap(id: String) async throws -> PartsMap { try await client.send("GET", "vehicles/\(seg(id))/parts-map") }
    func plateScan(_ body: PlateScanRequest) async throws -> PlateScanResult { try await client.send("POST", "plates/scans", body: body) }
    func recognizePlate(jpeg: Data) async throws -> PlateRecognition {
        try await client.sendMultipart("plates/recognize", parts: [.file("image", filename: "plate.jpg", mimeType: "image/jpeg", data: jpeg)])
    }

    /* ------------------------------------------------------------------------- orders */

    func orders(scope: String = "active", status: String? = nil, mine: Bool? = nil, cursor: String? = nil, limit: Int = 30) async throws -> OrderList {
        try await client.send("GET", "orders", query: [
            "scope": scope, "status": status, "mine": mine.map { $0 ? "true" : "false" }, "cursor": cursor, "limit": String(limit),
        ])
    }
    func assignees(branchId: String? = nil) async throws -> [Assignee] {
        try await client.send("GET", "orders/assignees", query: ["branchId": branchId])
    }
    func createOrder(_ body: OrderCreateRequest, key: String? = nil) async throws -> OrderDetail {
        try await client.send("POST", "orders", body: body, headers: ["Idempotency-Key": key])
    }
    func order(id: String) async throws -> OrderDetail { try await client.send("GET", "orders/\(seg(id))") }
    func startOrder(id: String) async throws -> OrderDetail { try await client.send("POST", "orders/\(seg(id))/start") }
    func readyOrder(id: String) async throws -> OrderDetail { try await client.send("POST", "orders/\(seg(id))/ready") }
    func reopenOrder(id: String) async throws -> OrderDetail { try await client.send("POST", "orders/\(seg(id))/reopen") }
    func cancelOrder(id: String, _ body: ReasonRequest) async throws -> OrderDetail {
        try await client.send("POST", "orders/\(seg(id))/cancel", body: body)
    }
    func addOrderItem(id: String, _ body: ItemInput, key: String? = nil) async throws -> OrderDetail {
        try await client.send("POST", "orders/\(seg(id))/items", body: body, headers: ["Idempotency-Key": key])
    }
    func updateOrderItem(id: String, itemId: String, _ body: ItemPatch) async throws -> OrderDetail {
        try await client.send("PATCH", "orders/\(seg(id))/items/\(seg(itemId))", body: body)
    }
    func removeOrderItem(id: String, itemId: String) async throws -> OrderDetail {
        try await client.send("DELETE", "orders/\(seg(id))/items/\(seg(itemId))")
    }
    func startItem(id: String, itemId: String, key: String? = nil) async throws -> OrderDetail {
        try await client.send("POST", "orders/\(seg(id))/items/\(seg(itemId))/start", headers: ["Idempotency-Key": key])
    }
    func pauseItem(id: String, itemId: String, key: String? = nil) async throws -> OrderDetail {
        try await client.send("POST", "orders/\(seg(id))/items/\(seg(itemId))/pause", headers: ["Idempotency-Key": key])
    }
    func doneItem(id: String, itemId: String, _ body: DoneRequest, key: String? = nil) async throws -> OrderDetail {
        try await client.send("POST", "orders/\(seg(id))/items/\(seg(itemId))/done", body: body, headers: ["Idempotency-Key": key])
    }
    func skipItem(id: String, itemId: String, _ body: ReasonRequest, key: String? = nil) async throws -> OrderDetail {
        try await client.send("POST", "orders/\(seg(id))/items/\(seg(itemId))/skip", body: body, headers: ["Idempotency-Key": key])
    }

    /* -------------------------------------------------- photos + voice notes */

    func startAttachment(id: String, _ body: AttachmentStart) async throws -> AttachmentUpload {
        try await client.send("POST", "orders/\(seg(id))/attachments", body: body)
    }
    func confirmAttachment(id: String, fileId: String) async throws -> Attachment {
        try await client.send("POST", "orders/\(seg(id))/attachments/\(seg(fileId))/confirm")
    }
    func attachments(id: String) async throws -> [Attachment] {
        try await client.send("GET", "orders/\(seg(id))/attachments")
    }
    func removeAttachment(id: String, fileId: String) async throws -> DeletedResponse {
        try await client.send("DELETE", "orders/\(seg(id))/attachments/\(seg(fileId))")
    }

    /* -------------------------------------------------------------------- AI consent */

    func aiConsent() async throws -> AiConsent { try await client.send("GET", "station/ai-consent") }
    func setAiConsent(_ body: AiConsentRequest) async throws -> AiConsent { try await client.send("PUT", "station/ai-consent", body: body) }

    /* ----------------------------------------------------------------- 13-15 checkout */

    func checkout(id: String, _ body: CheckoutRequest, key: String) async throws -> Receipt {
        try await client.send("POST", "orders/\(seg(id))/checkout", body: body, headers: ["Idempotency-Key": key])
    }
    func orderReceipt(id: String) async throws -> Receipt { try await client.send("GET", "orders/\(seg(id))/receipt") }
    func receipt(id: String) async throws -> Receipt { try await client.send("GET", "receipts/\(seg(id))") }
    func refund(id: String, _ body: RefundRequest, key: String) async throws -> Receipt {
        try await client.send("POST", "receipts/\(seg(id))/refunds", body: body, headers: ["Idempotency-Key": key])
    }
    func receiptPdf(id: String) async throws -> SignedLink { try await client.send("GET", "receipts/\(seg(id))/pdf") }
    func resendReceipt(id: String) async throws -> Queued { try await client.send("POST", "receipts/\(seg(id))/whatsapp") }

    /* ----------------------------------------------------------------- attendance */

    func attendanceMe() async throws -> AttendanceMe { try await client.send("GET", "attendance/me") }
    func attendanceChallenge(_ body: ChallengeRequest) async throws -> AttendanceChallenge {
        try await client.send("POST", "attendance/challenges", body: body)
    }
    func checkIn(meta: CheckMeta, frames: [Data]) async throws -> CheckResult {
        var parts: [MultipartPart] = [try .json("meta", value: meta)]
        for (i, d) in frames.enumerated() { parts.append(.file("frames", filename: "frame\(i).jpg", mimeType: "image/jpeg", data: d)) }
        return try await client.sendMultipart("attendance/check-in", parts: parts)
    }
    func checkOut(meta: CheckMeta, frames: [Data]) async throws -> CheckResult {
        var parts: [MultipartPart] = [try .json("meta", value: meta)]
        for (i, d) in frames.enumerated() { parts.append(.file("frames", filename: "frame\(i).jpg", mimeType: "image/jpeg", data: d)) }
        return try await client.sendMultipart("attendance/check-out", parts: parts)
    }
    func attendancePings(_ body: PingBatch) async throws -> PingResult { try await client.send("POST", "attendance/pings", body: body) }
    func attendanceBoard(date: String? = nil, branchId: String? = nil) async throws -> AttendanceBoard {
        try await client.send("GET", "attendance/board", query: ["date": date, "branchId": branchId])
    }
    func manualAttendance(_ body: ManualAttendanceRequest) async throws -> AttendanceRecord {
        try await client.send("POST", "attendance/manual", body: body)
    }
    func enrolFaceFrames(id: String, meta: FaceFramesMeta, frames: [Data]) async throws -> FaceStatus {
        var parts: [MultipartPart] = [try .json("meta", value: meta)]
        for (i, d) in frames.enumerated() { parts.append(.file("frames", filename: "frame\(i).jpg", mimeType: "image/jpeg", data: d)) }
        return try await client.sendMultipart("workers/\(seg(id))/face/enrollments/frames", parts: parts)
    }

    /* ------------------------------------------------------------ money & dashboards */

    func ownerDashboard(range: String, branchId: String? = nil) async throws -> OwnerDashboard {
        try await client.send("GET", "dashboard/owner", query: ["range": range, "branchId": branchId])
    }
    func financeDashboard(from: String, to: String, branchId: String? = nil) async throws -> FinanceDashboard {
        try await client.send("GET", "dashboard/finance", query: ["from": from, "to": to, "branchId": branchId])
    }
    func performance(from: String, to: String, branchId: String? = nil) async throws -> PerformanceReport {
        try await client.send("GET", "reports/performance", query: ["from": from, "to": to, "branchId": branchId])
    }
    func movements(kind: String, branchId: String? = nil, cursor: String? = nil) async throws -> MovementPage {
        try await client.send("GET", "money/movements", query: ["kind": kind, "branchId": branchId, "cursor": cursor])
    }
    func cashDrawer(branchId: String, date: String? = nil) async throws -> CashDrawer {
        try await client.send("GET", "cash-drawer", query: ["branchId": branchId, "date": date])
    }
    func closeDrawer(_ body: DrawerCloseRequest, key: String) async throws -> CashDrawer {
        try await client.send("POST", "cash-drawer/close", body: body, headers: ["Idempotency-Key": key])
    }

    /* ------------------------------------------------------------ data & system */

    func notifications(cursor: String? = nil, limit: Int = 30) async throws -> NotificationPage {
        try await client.send("GET", "notifications", query: ["cursor": cursor, "limit": String(limit)])
    }
    func unreadCount() async throws -> UnreadCount { try await client.send("GET", "notifications/unread-count") }
    func markRead(_ body: ReadRequest) async throws -> Marked { try await client.send("POST", "notifications/read", body: body) }
    func setPushToken(_ body: PushTokenRequest) async throws {
        let _: EmptyResponse = try await client.send("PUT", "me/push-token", body: body)
    }
    func stationSettings() async throws -> StationSettings { try await client.send("GET", "station/settings") }
    func updateStationSettings(_ body: SettingsPatch) async throws -> StationSettings {
        try await client.send("PATCH", "station/settings", body: body)
    }
    func stationPlan() async throws -> StationPlan { try await client.send("GET", "station/plan") }
    func supportAccess() async throws -> SupportAccess { try await client.send("GET", "station/support-access") }
    func grantSupport(_ body: SupportGrantRequest) async throws -> SupportAccess {
        try await client.send("POST", "station/support-access", body: body)
    }
    func revokeSupport() async throws -> SupportAccess { try await client.send("DELETE", "station/support-access") }
    func audit(category: String? = nil, beforeSeq: Int64? = nil, limit: Int = 40) async throws -> AuditPage {
        try await client.send("GET", "audit", query: ["category": category, "beforeSeq": beforeSeq.map(String.init), "limit": String(limit)])
    }
    func roles() async throws -> [StationRole] { try await client.send("GET", "roles") }
    func permissionCatalogue() async throws -> [PermissionDef] { try await client.send("GET", "permissions") }
    func createRole(_ body: RoleCreateRequest) async throws -> StationRole { try await client.send("POST", "roles", body: body) }
    func setRolePermissions(id: String, _ body: RolePermissionsRequest) async throws -> StationRole {
        try await client.send("PUT", "roles/\(seg(id))/permissions", body: body)
    }
    func deleteRole(id: String) async throws {
        let _: EmptyResponse = try await client.send("DELETE", "roles/\(seg(id))")
    }
    func setUserRoles(id: String, _ body: UserRolesRequest) async throws -> JSONValue {
        try await client.send("PUT", "users/\(seg(id))/roles", body: body)
    }
    func taxRates() async throws -> [TaxRate] { try await client.send("GET", "tax-rates") }
    func setTaxRate(code: String, _ body: TaxRateRequest) async throws -> [TaxRate] {
        try await client.send("PUT", "tax-rates/\(seg(code))", body: body)
    }
    func setWorkerBranches(id: String, _ body: WorkerBranchesRequest) async throws -> WorkerDetail {
        try await client.send("PUT", "workers/\(seg(id))/branches", body: body)
    }
    func export(dataset: String, format: String = "xlsx", from: String? = nil, to: String? = nil, lang: String? = nil) async throws -> Data {
        try await client.sendRaw("GET", "exports/\(seg(dataset))", query: ["format": format, "from": from, "to": to, "lang": lang])
    }
    func financePdf(from: String? = nil, to: String? = nil, lang: String? = nil) async throws -> Data {
        try await client.sendRaw("GET", "exports/finance-summary.pdf", query: ["from": from, "to": to, "lang": lang])
    }
}
