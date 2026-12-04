import SwiftUI
import Observation

/* ============================================================================================
 * Core station helpers: money formatting (KWD / fils), StationRepository, UiError,
 * OfflineQueue (S10), Access (permissions), StationScreen enum (all 42 screens), StationNav.
 * ========================================================================================== */

/// Kuwaiti dinar has 1000 fils: amounts are kept in fils and shown with 3 decimals, e.g. 16000 -> "16.000 KWD".
func kwd(_ fils: Int64, arabic: Bool = false) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.minimumFractionDigits = 3
    f.maximumFractionDigits = 3
    f.locale = Locale(identifier: "en_US")
    let n = f.string(from: NSNumber(value: Double(fils) / 1000.0)) ?? String(format: "%.3f", Double(fils) / 1000.0)
    return arabic ? "\(n) د.ك" : "\(n) KWD"
}

func kwd(_ fils: Int, arabic: Bool = false) -> String { kwd(Int64(fils), arabic: arabic) }

@MainActor
func money(_ fils: Int64) -> String { kwd(fils, arabic: isArabic) }

@MainActor
func money(_ fils: Int) -> String { kwd(Int64(fils), arabic: isArabic) }

/// Parse KWD text ("12.500") into fils (12500).
func parseFils(_ text: String) -> Int64? {
    let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "")
    guard !cleaned.isEmpty, let v = Double(cleaned), v >= 0 else { return nil }
    return Int64((v * 1000.0).rounded())
}

/* ---------------------------------------------------------------------------- repository */

final class StationRepository: @unchecked Sendable {
    let api: CarServicesApi
    init(api: CarServicesApi) { self.api = api }

    func call<T: Sendable>(_ block: @escaping (CarServicesApi) async throws -> T) async -> ApiResult<T> {
        await apiCall { try await block(self.api) }
    }
}

struct UiError: Equatable, Sendable {
    let code: String
    let detail: String?
    init(_ code: String, detail: String? = nil) { self.code = code; self.detail = detail }

    @MainActor
    var text: String {
        switch code {
        case "QUEUED": return l("No connection - saved on this phone. It is sent when the internet is back.", "لا يوجد اتصال - تم الحفظ على الهاتف. يُرسل عند عودة الإنترنت.")
        case "SAVE_FAILED": return l("The file could not be saved there. Pick another place.", "تعذر حفظ الملف هناك. اختر مكاناً آخر.")
        case "PDF_UNAVAILABLE": return l("PDF export is not set up on the server yet. Use Excel.", "تصدير PDF غير مُعد على الخادم بعد. استخدم Excel.")
        case "SUPPORT_ACCESS_ACTIVE": return l("Support access is already on. End it first.", "وصول الدعم مفعل بالفعل. أنهِه أولاً.")
        case "PLAN_LIMIT": return l("Custom roles are part of the Pro plan.", "الأدوار المخصصة ضمن باقة Pro.")
        case "OWNER_ROLE_LOCKED": return l("The owner role always has every permission.", "دور المالك لديه كل الصلاحيات دائماً.")
        case "OWNER_ONLY": return l("Only an owner can make someone an owner.", "فقط المالك يمكنه تعيين مالك.")
        case "ROLE_IN_USE": return l("Move the people in this role to another role first.", "انقل أصحاب هذا الدور إلى دور آخر أولاً.")
        case "ROLE_EXISTS": return l("A role with this name already exists.", "يوجد دور بنفس الاسم.")
        case "NETWORK": return l("No connection. Check the internet and try again.", "لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى.")
        case "PLAN_LIMIT_REACHED": return l("Your plan is full. Upgrade the plan or deactivate someone first.", "باقتك ممتلئة. قم بترقية الباقة أو إيقاف أحد الموظفين أولاً.")
        case "USERNAME_TAKEN": return l("This username is already used. Try another one.", "اسم المستخدم مستخدم بالفعل. جرّب اسماً آخر.")
        case "VERSION_CONFLICT": return l("Someone else changed this just now. It was reloaded - check and save again.", "قام شخص آخر بتعديل هذا للتو. تم التحديث - راجع واحفظ مرة أخرى.")
        case "FACE_BELONGS_TO_OTHER_WORKER": return l("This face is already enrolled for another worker.", "هذا الوجه مسجل بالفعل لعامل آخر.")
        case "FACE_FRAMES_REJECTED", "FACE_FRAMES_INCONSISTENT": return l("The frames were not good enough. Try again in better light.", "اللقطات ليست جيدة بما يكفي. حاول مرة أخرى في إضاءة أفضل.")
        case "GEOFENCE_INVALID": return l("The check-in area is not valid.", "نطاق الحضور غير صالح.")
        case "BRANCH_NAME_TAKEN": return l("Another branch already has this name.", "يوجد فرع آخر بنفس الاسم.")
        case "SETUP_INCOMPLETE": return l("Finish every step first.", "أكمل جميع الخطوات أولاً.")
        case "FORBIDDEN", "CANNOT_GRANT", "FIELD_NOT_ALLOWED": return l("You don't have permission for this.", "ليس لديك صلاحية لهذا الإجراء.")
        case "NOT_FOUND": return l("Not found. It may have been removed.", "غير موجود. ربما تم حذفه.")
        case "VALIDATION_FAILED": return l("Some fields are not valid. Check them and try again.", "بعض الحقول غير صحيحة. راجعها وحاول مرة أخرى.")
        case "PLATE_INVALID": return l("Not a Kuwaiti plate: code 1–99 and a number up to 5 digits.", "ليست لوحة كويتية: رمز من ١ إلى ٩٩ ورقم حتى ٥ خانات.")
        case "PLATE_EXISTS": return l("This plate is already registered. Opening that car.", "هذه اللوحة مسجلة بالفعل. سيتم فتح السيارة.")
        case "NAME_REQUIRED": return l("Type the customer's name too.", "اكتب اسم العميل أيضاً.")
        case "PHONE_INVALID": return l("The mobile number is not valid (8 digits, starting 4, 5, 6 or 9).", "رقم الهاتف غير صحيح (٨ أرقام تبدأ بـ ٤ أو ٥ أو ٦ أو ٩).")
        case "CUSTOMER_EXISTS": return l("A customer with this mobile already exists.", "يوجد عميل بنفس رقم الهاتف.")
        case "PRICE_INVALID": return l("Type the price in KWD, e.g. 12.500", "اكتب السعر بالدينار، مثل 12.500")
        case "SERVICE_NAME_TAKEN": return l("Another service already has this name.", "توجد خدمة أخرى بنفس الاسم.")
        case "FUTURE_PRICE_EXISTS": return l("A later price is already scheduled for this service.", "يوجد سعر لاحق مجدول لهذه الخدمة.")
        case "SERVICE_RETIRED": return l("This service is retired.", "هذه الخدمة موقوفة.")
        case "NO_PRICE": return l("This service has no price yet. Set a price first.", "لا يوجد سعر لهذه الخدمة. حدد السعر أولاً.")
        case "PDF_NOT_READY": return l("The PDF is still being prepared. Try again in a few seconds.", "ملف PDF قيد التجهيز. حاول بعد ثوانٍ.")
        case "TOTAL_CHANGED": return l("The bill changed. Go back and check it again.", "تغيرت الفاتورة. ارجع وراجعها مرة أخرى.")
        case "AMOUNT_MISMATCH", "PAYMENT_INCOMPLETE": return l("The payments must add up to the total.", "يجب أن يساوي مجموع الدفعات الإجمالي.")
        case "TENDERED_TOO_LOW": return l("Cash received is less than the amount due.", "المبلغ المستلم أقل من المستحق.")
        case "CARD_DATA_REFUSED": return l("Never type the card number. Use the approval number on the terminal receipt.", "لا تكتب رقم البطاقة أبداً. استخدم رقم الموافقة من إيصال الجهاز.")
        case "REFERENCE_REQUIRED": return l("Type the reference number from the terminal receipt.", "اكتب رقم المرجع من إيصال الجهاز.")
        case "ORDER_ALREADY_PAID": return l("This order is already paid.", "تم دفع هذا الطلب بالفعل.")
        case "REFUND_TOO_LARGE": return l("More than what is left to refund.", "أكثر من المبلغ المتبقي للاسترجاع.")
        case "NO_WHATSAPP_CONSENT": return l("The customer did not agree to WhatsApp.", "لم يوافق العميل على واتساب.")
        case "FILE_TOO_LARGE": return l("Files up to 5 MB.", "الملفات حتى ٥ ميجابايت.")
        case "FILE_TYPE", "FILE_REJECTED": return l("This file type is not allowed.", "نوع الملف غير مسموح.")
        case "STORAGE_UNAVAILABLE": return l("File storage is not available right now.", "تخزين الملفات غير متاح حالياً.")
        case "ORDER_STATE": return l("This order cannot be changed in its current state.", "لا يمكن تعديل هذا الطلب في حالته الحالية.")
        case "JOBS_NOT_DONE": return l("Finish or skip every job first.", "أنهِ أو تخطَّ كل الأعمال أولاً.")
        case "ORDER_ALREADY_OPEN": return l("This car already has an open order.", "هذه السيارة لديها طلب مفتوح بالفعل.")
        case "LOCATION_UNAVAILABLE": return l("Location is off or not allowed. Turn on GPS and allow location.", "الموقع مغلق أو غير مسموح. شغّل GPS واسمح بالموقع.")
        case "CAMERA_UNAVAILABLE": return l("The camera did not start. Close other camera apps and try again.", "لم تعمل الكاميرا. أغلق تطبيقات الكاميرا الأخرى وحاول مرة أخرى.")
        case "FACE_NOT_ENROLLED": return l("Your face is not enrolled yet. Ask your manager.", "وجهك غير مسجل بعد. راجع المدير.")
        case "FACE_REENROL_REQUIRED": return l("Your face must be enrolled again with the new face check. Ask your manager.", "يجب إعادة تسجيل وجهك بنظام التحقق الجديد. راجع المدير.")
        case "FACE_SERVICE_UNAVAILABLE": return l("Face check is not available right now. Ask your manager to check you in.", "التحقق بالوجه غير متاح الآن. اطلب من المدير تسجيلك.")
        case "ALREADY_CHECKED_IN": return l("You are already checked in.", "أنت مسجل الحضور بالفعل.")
        case "NOT_CHECKED_IN": return l("Not checked in.", "لم يتم تسجيل الحضور.")
        case "CHALLENGE_USED", "CHALLENGE_EXPIRED", "CHALLENGE_INVALID": return l("That took too long. Start again.", "استغرق ذلك وقتاً طويلاً. ابدأ من جديد.")
        case "NO_BRANCH": return l("No branch is assigned.", "لا يوجد فرع مخصص.")
        case "LIVENESS_FAILED": return l("We could not confirm a live face. Try again in good light.", "لم نتأكد من وجه حي. حاول مرة أخرى في إضاءة جيدة.")
        case "SELF_CORRECTION": return l("Someone else must do this for you.", "يجب أن يقوم شخص آخر بهذا لك.")
        case "NOT_YOURSELF": return l("You can't do this to your own account.", "لا يمكنك فعل هذا لحسابك.")
        default: return detail ?? l("Something went wrong (\(code)).", "حدث خطأ (\(code)).")
        }
    }
}

extension ApiResult {
    var uiError: UiError? {
        switch self {
        case .success: return nil
        case .failure(let p): return UiError(p.code, detail: p.detail)
        case .networkError: return UiError("NETWORK")
        }
    }
}

/* ------------------------------------------------------------------------ offline queue (S10) */

struct PendingAction: Codable, Sendable, Hashable, Identifiable {
    var id: String
    var kind: String // start | pause | done | skip
    var orderId: String
    var itemId: String
    var label: String
    var reason: String? = nil
    var note: String? = nil
    var outcomes: [PartOutcome] = []
    var createdAt: TimeInterval = Date().timeIntervalSince1970
    var failed: String? = nil
}

@MainActor
@Observable
final class OfflineQueue {
    static let shared = OfflineQueue()

    private(set) var items: [PendingAction] = []
    private(set) var lastSync: Date? = nil
    private var flushing = false
    private let fileURL: URL

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("offline_queue.json")
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([PendingAction].self, from: data) {
            self.items = decoded
        }
    }

    func add(kind: String, orderId: String, itemId: String, label: String, reason: String? = nil, done: DoneRequest? = nil) {
        items.append(PendingAction(
            id: UUID().uuidString, kind: kind, orderId: orderId, itemId: itemId, label: label,
            reason: reason, note: done?.note, outcomes: done?.outcomes ?? []
        ))
        save()
    }

    func discard(_ id: String) {
        items.removeAll { $0.id == id }
        save()
    }

    func clear() {
        items.removeAll()
        save()
    }

    @discardableResult
    func flush(repo: StationRepository) async -> Int {
        guard !flushing else { return 0 }
        flushing = true
        defer { flushing = false }
        var sent = 0
        let pending = items.filter { $0.failed == nil }
        for a in pending {
            let r: ApiResult<OrderDetail> = await repo.call { api in
                switch a.kind {
                case "start": return try await api.startItem(id: a.orderId, itemId: a.itemId, key: a.id)
                case "pause": return try await api.pauseItem(id: a.orderId, itemId: a.itemId, key: a.id)
                case "done": return try await api.doneItem(id: a.orderId, itemId: a.itemId, DoneRequest(outcomes: a.outcomes, note: a.note), key: a.id)
                default: return try await api.skipItem(id: a.orderId, itemId: a.itemId, ReasonRequest(reason: a.reason ?? "-"), key: a.id)
                }
            }
            switch r {
            case .success:
                items.removeAll { $0.id == a.id }
                sent += 1
            case .failure(let p):
                if let idx = items.firstIndex(where: { $0.id == a.id }) { items[idx].failed = p.code }
            case .networkError:
                break
            }
        }
        if items.allSatisfy({ $0.failed != nil }) { lastSync = Date() }
        save()
        return sent
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}

/* ------------------------------------------------------------------- screens, access & nav */

enum ScreenGroup: CaseIterable, Hashable {
    case day, cars, owner, team, setup, system, account

    var en: String {
        switch self {
        case .day: "My day"
        case .cars: "Cars & orders"
        case .owner: "Owner & money"
        case .team: "Team"
        case .setup: "Station setup"
        case .system: "Data & system"
        case .account: "My account"
        }
    }
    var ar: String {
        switch self {
        case .day: "يومي"
        case .cars: "السيارات والطلبات"
        case .owner: "المالك والمال"
        case .team: "الفريق"
        case .setup: "إعداد المحطة"
        case .system: "البيانات والنظام"
        case .account: "حسابي"
        }
    }
}

/// Every station screen from the mobile spec (42 screens, 1:1 with Android `Screen`).
enum StationScreen: String, CaseIterable, Hashable, Identifiable {
    case s2, w7
    case checkIn, checkInOk, checkInRefused, checkOut
    case scan, newCar, returning, history, repairs, inProgress, checkout, payment, paid, customer
    case dashboard, attendance, performance, finance, payments, drawer
    case w1, w2, w3, w4, w5, w6
    case s3, s4, acc19, services, tax, roles
    case excel, activity, notifications, settings, plan, ai, support, offline

    var id: String { rawValue }

    var code: String {
        switch self {
        case .s2: "S2"; case .w7: "W7"
        case .checkIn: "03"; case .checkInOk: "04"; case .checkInRefused: "05"; case .checkOut: "06"
        case .scan: "07"; case .newCar: "08"; case .returning: "09"; case .history: "10"
        case .repairs: "11"; case .inProgress: "12"; case .checkout: "13"; case .payment: "14"; case .paid: "15"; case .customer: "22"
        case .dashboard: "16"; case .attendance: "17"; case .performance: "18"; case .finance: "23"; case .payments: "24"; case .drawer: "S11"
        case .w1: "W1"; case .w2: "W2"; case .w3: "W3"; case .w4: "W4"; case .w5: "W5"; case .w6: "W6"
        case .s3: "S3"; case .s4: "S4"; case .acc19: "19"; case .services: "20"; case .tax: "21"; case .roles: "S12"
        case .excel: "25"; case .activity: "26"; case .notifications: "S5"; case .settings: "S6"; case .plan: "S7"; case .ai: "S8"; case .support: "S9"; case .offline: "S10"
        }
    }

    var en: String {
        switch self {
        case .s2: "Password & 2-step"; case .w7: "My profile"
        case .checkIn: "Check in"; case .checkInOk: "Check-in confirmed"; case .checkInRefused: "Check-in refused"; case .checkOut: "Check-out summary"
        case .scan: "Scan plate"; case .newCar: "New car"; case .returning: "Returning car"; case .history: "Car history"
        case .repairs: "Problem & repairs"; case .inProgress: "Order in progress"; case .checkout: "Checkout"; case .payment: "Payment & WhatsApp"; case .paid: "Paid"; case .customer: "Customer & car map"
        case .dashboard: "Owner dashboard"; case .attendance: "Attendance board"; case .performance: "Employee performance"; case .finance: "Finance"; case .payments: "Payments & corrections"; case .drawer: "Cash drawer close"
        case .w1: "Workers"; case .w2: "Add worker"; case .w3: "Worker profile"; case .w4: "Face enrollment"; case .w5: "Account & security"; case .w6: "Deactivate worker"
        case .s3: "Station setup"; case .s4: "Branches & geofence"; case .acc19: "Worker account & location"; case .services: "Services & prices"; case .tax: "Tax & permissions"; case .roles: "Custom roles"
        case .excel: "Excel import & export"; case .activity: "Activity log"; case .notifications: "Notifications"; case .settings: "Settings"; case .plan: "Plan & usage"; case .ai: "Station AI"; case .support: "Support access"; case .offline: "Offline & sync"
        }
    }

    var ar: String {
        switch self {
        case .s2: "كلمة المرور والتحقق"; case .w7: "ملفي"
        case .checkIn: "تسجيل الحضور"; case .checkInOk: "تم تسجيل الحضور"; case .checkInRefused: "تم رفض الحضور"; case .checkOut: "ملخص الانصراف"
        case .scan: "مسح اللوحة"; case .newCar: "سيارة جديدة"; case .returning: "سيارة عائدة"; case .history: "سجل السيارة"
        case .repairs: "المشكلة والإصلاحات"; case .inProgress: "طلب قيد التنفيذ"; case .checkout: "الدفع"; case .payment: "الدفع وواتساب"; case .paid: "تم الدفع"; case .customer: "العميل وخريطة السيارة"
        case .dashboard: "لوحة المالك"; case .attendance: "لوحة الحضور"; case .performance: "أداء الموظفين"; case .finance: "المالية"; case .payments: "المدفوعات والتصحيحات"; case .drawer: "إغلاق الخزينة"
        case .w1: "العمال"; case .w2: "إضافة عامل"; case .w3: "ملف العامل"; case .w4: "تسجيل الوجه"; case .w5: "الحساب والأمان"; case .w6: "إيقاف عامل"
        case .s3: "إعداد المحطة"; case .s4: "الفروع والنطاق"; case .acc19: "حساب وموقع العامل"; case .services: "الخدمات والأسعار"; case .tax: "الضريبة والصلاحيات"; case .roles: "أدوار مخصصة"
        case .excel: "استيراد وتصدير Excel"; case .activity: "سجل النشاط"; case .notifications: "الإشعارات"; case .settings: "الإعدادات"; case .plan: "الباقة والاستخدام"; case .ai: "ذكاء المحطة"; case .support: "وصول الدعم"; case .offline: "العمل دون اتصال"
        }
    }

    var icon: String {
        switch self {
        case .s2: "lock"; case .w7: "person"
        case .checkIn: "faceid"; case .checkInOk: "checkmark.circle"; case .checkInRefused: "nosign"; case .checkOut: "clock"
        case .scan: "doc.viewfinder"; case .newCar: "car"; case .returning: "checkmark.seal"; case .history: "clock.arrow.circlepath"
        case .repairs: "wrench.and.screwdriver"; case .inProgress: "timer"; case .checkout: "doc.text"; case .payment: "creditcard"; case .paid: "checkmark.circle"; case .customer: "car"
        case .dashboard: "chart.line.uptrend.xyaxis"; case .attendance: "person.3"; case .performance: "chart.bar"; case .finance: "wallet.pass"; case .payments: "banknote"; case .drawer: "tray.full"
        case .w1: "person.2"; case .w2: "person.badge.plus"; case .w3: "person.text.rectangle"; case .w4: "faceid"; case .w5: "person.badge.key"; case .w6: "nosign"
        case .s3: "storefront"; case .s4: "map"; case .acc19: "person.badge.key"; case .services: "slider.horizontal.3"; case .tax: "percent"; case .roles: "shield.lefthalf.filled"
        case .excel: "tablecells"; case .activity: "clock.arrow.circlepath"; case .notifications: "bell"; case .settings: "gearshape"; case .plan: "rosette"; case .ai: "sparkles"; case .support: "headphones"; case .offline: "icloud.slash"
        }
    }

    var group: ScreenGroup {
        switch self {
        case .s2, .w7: .account
        case .checkIn, .checkInOk, .checkInRefused, .checkOut: .day
        case .scan, .newCar, .returning, .history, .repairs, .inProgress, .checkout, .payment, .paid, .customer: .cars
        case .dashboard, .attendance, .performance, .finance, .payments, .drawer: .owner
        case .w1, .w2, .w3, .w4, .w5, .w6: .team
        case .s3, .s4, .acc19, .services, .tax, .roles: .setup
        case .excel, .activity, .notifications, .settings, .plan, .ai, .support, .offline: .system
        }
    }

    var needs: [String] {
        switch self {
        case .s2, .w7, .notifications, .offline: []
        case .checkIn, .checkInOk, .checkInRefused, .checkOut: ["attendance.checkin"]
        case .scan, .newCar, .returning, .repairs: ["orders.create"]
        case .history, .inProgress: ["orders.view"]
        case .checkout, .payment, .paid: ["payments.record"]
        case .customer: ["customers.view"]
        case .dashboard, .performance: ["reports.operations"]
        case .attendance: ["attendance.view"]
        case .finance: ["reports.finance"]
        case .payments: ["payments.view"]
        case .drawer: ["cash.close"]
        case .w1, .w3: ["workers.view"]
        case .w2: ["workers.create"]
        case .w4: ["workers.face.enroll"]
        case .w5, .acc19: ["workers.update"]
        case .w6: ["workers.deactivate"]
        case .s3, .settings, .plan, .ai: ["settings.manage"]
        case .s4: ["branches.manage"]
        case .services: ["catalog.manage"]
        case .tax: ["tax.manage"]
        case .roles: ["roles.manage"]
        case .excel: ["data.export"]
        case .activity: ["audit.view"]
        case .support: ["support_access.grant"]
        }
    }

    private static let flowSteps: Set<String> = ["04", "05", "08", "09", "10", "11", "12", "13", "14", "15", "22", "W3", "W4", "W5", "W6", "19"]
    var inMenu: Bool { !Self.flowSteps.contains(code) }

    @MainActor var title: String { l(en, ar) }
}

struct Access: Equatable, Sendable {
    let permissions: Set<String>
    func can(_ needs: String...) -> Bool { needs.allSatisfy { permissions.contains($0) } }
    func can(_ needs: [String]) -> Bool { needs.allSatisfy { permissions.contains($0) } }
    func can(_ screen: StationScreen) -> Bool { can(screen.needs) }

    var home: StationScreen? {
        if can(.dashboard) { return .dashboard }
        if can("attendance.checkin") { return nil }
        if can(.finance) { return .finance }
        return nil
    }
}

enum HomeTab: CaseIterable, Hashable {
    case home, orders, cars, more
    var en: String {
        switch self { case .home: "Home"; case .orders: "Orders"; case .cars: "Cars"; case .more: "More" }
    }
    var ar: String {
        switch self { case .home: "الرئيسية"; case .orders: "الطلبات"; case .cars: "السيارات"; case .more: "المزيد" }
    }
    var icon: String {
        switch self { case .home: "house"; case .orders: "doc.text"; case .cars: "car"; case .more: "square.grid.2x2" }
    }
}

@MainActor
@Observable
final class StationNav {
    var stack: [StationScreen] = []
    private(set) var workerId: String? = nil
    private(set) var vehicleId: String? = nil
    private(set) var customerId: String? = nil
    private(set) var plateKey: String? = nil
    private(set) var orderId: String? = nil
    private(set) var scanId: String? = nil
    var lastCheckResult: CheckResult? = nil
    var lastReceiptId: String? = nil

    func openWorker(_ id: String, screen: StationScreen) { workerId = id; open(screen) }
    func replaceWorker(_ id: String, screen: StationScreen) { workerId = id; replace(screen) }
    func openVehicle(_ id: String, screen: StationScreen, replace: Bool = false, scanId: String? = nil) {
        vehicleId = id
        if let scanId { self.scanId = scanId }
        if replace { self.replace(screen) } else { open(screen) }
    }
    func openCustomer(_ id: String, vehicle: String? = nil) { customerId = id; vehicleId = vehicle; scanId = nil; open(.customer) }
    func newCar(plate: String, replace: Bool = true, scanId: String? = nil) {
        plateKey = plate; self.scanId = scanId
        if replace { self.replace(.newCar) } else { open(.newCar) }
    }
    func openOrder(_ id: String, screen: StationScreen, replace: Bool = false) {
        orderId = id
        if replace { self.replace(screen) } else { open(screen) }
    }
    func open(_ screen: StationScreen) { withAnimation(.easeInOut(duration: 0.25)) { stack.append(screen) } }
    func back() { withAnimation(.easeInOut(duration: 0.25)) { if !stack.isEmpty { stack.removeLast() } } }
    func replace(_ screen: StationScreen) {
        withAnimation(.easeInOut(duration: 0.25)) {
            if !stack.isEmpty { stack.removeLast() }
            stack.append(screen)
        }
    }
    func home() { withAnimation(.easeInOut(duration: 0.25)) { stack.removeAll() } }
}

/* ------------------------------------------------------------------------ small shared bits */

struct InfoLine: View {
    let icon: String
    let text: String
    var color: Color = CarColors.textSecondary

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 14)).foregroundStyle(color)
            Text(text).carStyle(.bodyMedium, color: color)
        }
        .padding(.vertical, 3)
    }
}

struct Dot: View {
    let color: Color
    var body: some View { Circle().fill(color).frame(width: 8, height: 8) }
}

struct ErrorBanner: View {
    let error: UiError?
    var body: some View {
        if let error {
            GlassCard(padding: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(CarColors.orange)
                    Text(error.text).carStyle(.bodyMedium, color: CarColors.orangeDark)
                }
            }
        }
    }
}
