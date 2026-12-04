import Foundation

/// In-app strings so the EN / عربي toggle on Sign in switches instantly (mirrors Android App_Strings.kt).
enum AppStrings {
    private static let en: [String: String] = [
        "station": "Station",
        "bind_title": "Connect this phone",
        "bind_subtitle": "Type the station code your owner gave you, or scan the station QR.",
        "station_code": "Station code",
        "continue": "Continue",
        "welcome_back": "Welcome back",
        "signin_subtitle": "Sign in to start your day at the station.",
        "username": "Username",
        "password": "Password",
        "forgot_password": "Forgot password?",
        "sign_in": "Sign in",
        "or": "or",
        "unlock_face": "Unlock with face",
        "not_your_station": "Not your station?",
        "change_station": "Change station",
        "good_morning": "Good morning",
        "server": "Server",
        "server_ok": "Connected",
        "server_down": "Not reachable",
        "active_orders": "Active orders",
        "jobs_done": "Jobs done today",
        "ready_checkout": "Ready to check out",
        "scan_plate": "Scan plate",
        "sign_out": "Sign out",
        "roles": "Roles",
        "not_checked_in": "Not checked in yet",
        "check_in_hint": "Check in with your face at the station to start your shift.",
        "check_in": "Check in",
        "error_network": "Cannot reach the server. Check Wi-Fi and that the backend is running.",
    ]

    private static let ar: [String: String] = [
        "station": "المحطة",
        "bind_title": "ربط هذا الهاتف",
        "bind_subtitle": "اكتب كود المحطة الذي أعطاك إياه المالك، أو امسح رمز QR.",
        "station_code": "كود المحطة",
        "continue": "متابعة",
        "welcome_back": "مرحبًا بعودتك",
        "signin_subtitle": "سجّل الدخول لبدء يومك في المحطة.",
        "username": "اسم المستخدم",
        "password": "كلمة المرور",
        "forgot_password": "نسيت كلمة المرور؟",
        "sign_in": "تسجيل الدخول",
        "or": "أو",
        "unlock_face": "الدخول بالوجه",
        "not_your_station": "ليست محطتك؟",
        "change_station": "تغيير المحطة",
        "good_morning": "صباح الخير",
        "server": "الخادم",
        "server_ok": "متصل",
        "server_down": "غير متاح",
        "active_orders": "الطلبات النشطة",
        "jobs_done": "أعمال اليوم",
        "ready_checkout": "جاهز للدفع",
        "scan_plate": "مسح اللوحة",
        "sign_out": "تسجيل الخروج",
        "roles": "الأدوار",
        "not_checked_in": "لم تسجّل الحضور بعد",
        "check_in_hint": "سجّل حضورك بالوجه في المحطة لبدء ورديتك.",
        "check_in": "تسجيل الحضور",
        "error_network": "تعذّر الوصول إلى الخادم. تحقق من الشبكة وتشغيل الخادم.",
    ]

    static func get(_ key: String, _ language: AppLanguage) -> String {
        (language == .arabic ? ar[key] : en[key]) ?? en[key] ?? key
    }
}
