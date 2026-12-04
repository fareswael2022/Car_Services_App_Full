import SwiftUI
import Observation

/* ============================================================================================
 * Theme: typography, shapes and the EN / عربي language state.
 * Mirrors Android Car_Theme.kt + App_Strings.kt. Arabic switches the WHOLE layout to RTL.
 * ========================================================================================== */

enum AppLanguage: String, CaseIterable, Codable, Sendable {
    case english = "en"
    case arabic = "ar"

    static func fromCode(_ code: String?) -> AppLanguage { code == "ar" ? .arabic : .english }
    var code: String { rawValue }
    var layoutDirection: LayoutDirection { self == .arabic ? .rightToLeft : .leftToRight }
    var locale: Locale { Locale(identifier: self == .arabic ? "ar" : "en") }
}

/// Current UI language. Views that call `l(...)` / `tr(...)` in `body` re-render automatically
/// when it changes (Observation tracks the read), exactly like Compose's `LocalAppLanguage`.
@MainActor
@Observable
final class LanguageState {
    static let shared = LanguageState()
    var language: AppLanguage = .english
    private init() {}
}

/// Inline bilingual text for UI screens: `l("Orders", "الطلبات")`.
@MainActor
func l(_ en: String, _ ar: String) -> String {
    LanguageState.shared.language == .arabic ? ar : en
}

/// Usage inside views: `tr("sign_in")`.
@MainActor
func tr(_ key: String) -> String { AppStrings.get(key, LanguageState.shared.language) }

/// True while the UI is in Arabic.
@MainActor
var isArabic: Bool { LanguageState.shared.language == .arabic }

/* ----------------------------------------------------------------------------- typography */

/// Material-3 style roles used by the Android app (same sizes / weights / tracking).
/// SF Pro is the iOS design font; Arabic falls back to the system Arabic font automatically.
enum CarTextStyle {
    case displaySmall, headlineMedium, headlineSmall, titleMedium, bodyLarge, bodyMedium, labelMedium

    var size: CGFloat {
        switch self {
        case .displaySmall: 32
        case .headlineMedium: 26
        case .headlineSmall: 21
        case .titleMedium: 16
        case .bodyLarge: 16
        case .bodyMedium: 14
        case .labelMedium: 12
        }
    }

    var weight: Font.Weight {
        switch self {
        case .displaySmall, .headlineMedium, .headlineSmall: .heavy
        case .titleMedium: .bold
        case .bodyLarge, .bodyMedium: .regular
        case .labelMedium: .semibold
        }
    }

    var tracking: CGFloat {
        switch self {
        case .displaySmall: -0.8
        case .headlineMedium: -0.5
        case .headlineSmall: -0.3
        case .titleMedium: -0.1
        case .labelMedium: 0.2
        default: 0
        }
    }

    /// Extra line spacing so multi-line text matches the Compose lineHeight.
    var lineSpacing: CGFloat {
        switch self {
        case .displaySmall: 6
        case .headlineMedium: 6
        case .bodyLarge: 7
        case .bodyMedium: 7
        default: 0
        }
    }

    var font: Font { .system(size: size, weight: weight) }
}

extension View {
    /// `Text("…").carStyle(.titleMedium, color: CarColors.navy)`
    func carStyle(_ style: CarTextStyle, color: Color? = nil, weight: Font.Weight? = nil, size: CGFloat? = nil) -> some View {
        self
            .font(.system(size: size ?? style.size, weight: weight ?? style.weight))
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
            .foregroundStyle(color ?? CarColors.navyInk)
    }
}

/* --------------------------------------------------------------------------------- shapes */

enum CarShapes {
    static let field: CGFloat = 16      // small
    static let button: CGFloat = 18     // medium
    static let card: CGFloat = 22       // large
    static let sheet: CGFloat = 28      // extraLarge
    /// Glass cards in the UI kit use 26 (Android `CardShape`).
    static let glassCard: CGFloat = 26
}

/* ---------------------------------------------------------------------------------- theme */

/// App theme root: applies RTL for Arabic, the locale and the light colour scheme.
struct CarTheme<Content: View>: View {
    @State private var languageState = LanguageState.shared
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .environment(\.layoutDirection, languageState.language.layoutDirection)
            .environment(\.locale, languageState.language.locale)
            .tint(CarColors.teal)
            .preferredColorScheme(.light)
    }
}
