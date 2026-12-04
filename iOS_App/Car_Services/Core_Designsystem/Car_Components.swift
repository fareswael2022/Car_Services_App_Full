import SwiftUI

/// Primary navy button (same as `CarButton`) with a loading state for network actions.
struct CarPrimaryButton: View {
    let text: String
    var loading: Bool = false
    var enabled: Bool = true
    let action: () -> Void

    init(_ text: String, loading: Bool = false, enabled: Bool = true, action: @escaping () -> Void) {
        self.text = text; self.loading = loading; self.enabled = enabled; self.action = action
    }

    var body: some View {
        if !loading {
            CarButton(text, enabled: enabled, action: action)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: CarShapes.button, style: .continuous).fill(CarColors.navy)
                ProgressView().tint(CarColors.amber)
            }
            .frame(maxWidth: .infinity).frame(height: 56)
        }
    }
}

/// Text field used by the auth screens; same soft style as the rest of the app.
struct CarTextField: View {
    @Binding var value: String
    let label: String
    let icon: String
    var isPassword: Bool = false
    var keyboard: CarKeyboard = .text

    var body: some View {
        SoftField(label: label, value: $value, icon: icon, isPassword: isPassword, keyboard: keyboard)
    }
}

/// EN / عربي glass pill toggle (works on dark backgrounds).
struct LanguageToggle: View {
    let language: AppLanguage
    let onChange: (AppLanguage) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach([(AppLanguage.english, "EN"), (AppLanguage.arabic, "عربي")], id: \.0) { lang, label in
                let active = language == lang
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(active ? CarColors.navy : Color.white.opacity(0.75))
                    .frame(width: 58, height: 34)
                    .background(Capsule().fill(active ? Color.white : Color.clear))
                    .softClick { withAnimation(.easeInOut(duration: 0.2)) { onChange(lang) } }
            }
        }
        .padding(3)
        .background(Capsule().fill(Color.white.opacity(0.08)))
        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
    }
}

/// Brand mark: amber crescent glyph + wordmark, as on the website header.
struct BrandMark: View {
    var dark: Bool = true

    var body: some View {
        HStack(spacing: 0) {
            ZStack {
                Circle().fill(CarColors.amber)
                    .shadow(color: CarColors.amber.opacity(0.6), radius: 8, x: 0, y: 2)
                Circle().fill(CarColors.navy).frame(width: 18, height: 18)
            }
            .frame(width: 36, height: 36)
            Text("  GarageOS")
                .carStyle(.titleMedium, color: dark ? .white : CarColors.navy, weight: .heavy, size: 18)
        }
    }
}

/// Small status line.
struct StatusChip: View {
    let text: String
    let ok: Bool

    var body: some View {
        StatusPill(text: text, color: ok ? CarColors.teal : CarColors.orange).padding(.vertical, 4)
    }
}
