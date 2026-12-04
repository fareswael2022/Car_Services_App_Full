import SwiftUI
#if os(iOS)
import UIKit
#endif

/// S2 - finish setting up a new account (first sign-in): new password + 2-step verification + recovery codes.
struct AccountSetupScreen: View {
    @State var viewModel: SetupViewModel
    let onDone: () -> Void
    let onCancel: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var noApp = false

    private var steps: [SetupStep] {
        var list: [SetupStep] = []
        if viewModel.hadPasswordStep { list.append(.password) }
        if viewModel.needsTwoStep { list.append(contentsOf: [.twoStepIntro, .twoStepCode, .recoveryCodes]) }
        return list.isEmpty ? [.password] : list
    }

    var body: some View {
        let cancel: () -> Void = { viewModel.cancel(); onCancel() }
        CarPage(
            title: l("Set up your account", "إعداد حسابك"),
            subtitle: viewModel.displayName.isEmpty ? nil : viewModel.displayName,
            onBack: viewModel.step == .recoveryCodes ? nil : cancel,
            bottomBar: {
                FloatingActionBar {
                    switch viewModel.step {
                    case .password:
                        CarButton(
                            l("Save password", "حفظ كلمة المرور"), icon: "lock",
                            enabled: !viewModel.loading && !viewModel.currentPassword.isEmpty && viewModel.newPassword.count >= viewModel.minLength && !viewModel.confirmPassword.isEmpty
                        ) { viewModel.savePassword() }
                    case .twoStepIntro:
                        CarButton(l("Turn on 2-step verification", "تفعيل التحقق بخطوتين"), icon: "shield", enabled: !viewModel.loading) {
                            viewModel.startTwoStep()
                        }
                    case .twoStepCode:
                        CarButton(l("Verify and turn on", "تحقق وفعّل"), icon: "checkmark.circle", enabled: !viewModel.loading && viewModel.code.count == 6) {
                            viewModel.enableTwoStep()
                        }
                    case .recoveryCodes:
                        CarButton(l("I saved them, continue", "حفظتها، متابعة"), tone: CarColors.teal, enabled: viewModel.savedCodes) {
                            viewModel.finish()
                        }
                    case .done:
                        EmptyView()
                    }
                }
            }
        ) {
            CarStepper(steps: steps.count, current: steps.firstIndex(of: viewModel.step) ?? 0)
            VStack(alignment: .leading, spacing: 14) {
                switch viewModel.step {
                case .password: passwordStep
                case .twoStepIntro: twoStepIntro
                case .twoStepCode: twoStepCode
                case .recoveryCodes: recoveryStep
                case .done: EmptyView()
                }
                if let err = authErrorText(viewModel.errorCode, arabic: isArabic) {
                    Text(err).carStyle(.bodyMedium, color: CarColors.orangeDark)
                }
            }
        }
        .onAppear { if viewModel.expired { onCancel() } }
        .onChange(of: viewModel.step) { _, s in if s == .done { onDone() } }
    }

    @ViewBuilder private var passwordStep: some View {
        let new = viewModel.newPassword
        let name = viewModel.username.lowercased()
        let classes = [
            new.range(of: "[a-z]", options: .regularExpression) != nil,
            new.range(of: "[A-Z]", options: .regularExpression) != nil,
            new.range(of: "[0-9]", options: .regularExpression) != nil,
            new.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil,
        ].filter { $0 }.count
        let rules: [(String, Bool)] = [
            (l("At least \(viewModel.minLength) characters", "\(viewModel.minLength) أحرف على الأقل"), new.count >= viewModel.minLength),
            (l("3 of: lower case, UPPER case, number, symbol", "٣ من: حروف صغيرة، كبيرة، أرقام، رموز"), classes >= 3),
            (l("Does not contain your username", "لا يحتوي على اسم المستخدم"), !new.isEmpty && (name.count < 3 || !new.lowercased().contains(name))),
            (l("Both passwords match", "كلمتا المرور متطابقتان"), !new.isEmpty && new == viewModel.confirmPassword),
        ]
        Text(l("Choose your own password", "اختر كلمة مرور خاصة بك")).carStyle(.headlineSmall, color: CarColors.navy)
        Text(l("Replace the temporary password you were given. Your other phones will be signed out.", "استبدل كلمة المرور المؤقتة. سيتم تسجيل خروجك من الهواتف الأخرى.")).carStyle(.bodyMedium, color: CarColors.textSecondary)
        SoftField(label: l("Current (temporary) password", "كلمة المرور الحالية (المؤقتة)"), value: $viewModel.currentPassword, icon: "key", isPassword: true)
        SoftField(label: l("New password", "كلمة المرور الجديدة"), value: $viewModel.newPassword, icon: "lock", isPassword: true)
        SoftField(label: l("Confirm new password", "تأكيد كلمة المرور"), value: $viewModel.confirmPassword, icon: "lock", isPassword: true)
        GlassCard(padding: 14, spacing: 6) {
            ForEach(Array(rules.enumerated()), id: \.offset) { _, pair in
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle").font(.system(size: 16)).foregroundStyle(pair.1 ? CarColors.teal : CarColors.divider)
                    Text(pair.0).carStyle(.bodyMedium, color: pair.1 ? CarColors.navyInk : CarColors.textSecondary)
                }
            }
            Spacer().frame(height: 4)
            MeterBar(progress: Double(rules.filter(\.1).count) / Double(rules.count))
        }
    }

    @ViewBuilder private var twoStepIntro: some View {
        VStack(spacing: 12) {
            Glyph(icon: "shield", size: 88, active: true)
            Text(l("Protect your station", "احمِ محطتك")).carStyle(.headlineSmall, color: CarColors.navy).multilineTextAlignment(.center)
            Text(l("Your account can see money and manage people, so signing in also needs a 6-digit code from an authenticator app (Google Authenticator, Microsoft Authenticator or Authy).",
                   "حسابك يرى الأموال ويدير الأشخاص، لذلك يحتاج الدخول أيضاً رمزاً من ٦ أرقام من تطبيق مصادقة (Google Authenticator أو Microsoft Authenticator أو Authy)."))
                .carStyle(.bodyMedium, color: CarColors.textSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.top, 12)
    }

    @ViewBuilder private var twoStepCode: some View {
        let grouped = stride(from: 0, to: (viewModel.secret ?? "").count, by: 4).map { i -> String in
            let s = viewModel.secret ?? ""
            let start = s.index(s.startIndex, offsetBy: i)
            let end = s.index(start, offsetBy: min(4, s.distance(from: start, to: s.endIndex)))
            return String(s[start..<end])
        }.joined(separator: " ")

        Text(l("1. Add GarageOS to your authenticator", "١. أضف GarageOS إلى تطبيق المصادقة")).carStyle(.titleMedium, color: CarColors.navy)
        GhostButton(l("Open authenticator app", "افتح تطبيق المصادقة"), icon: "arrow.up.right.square", color: CarColors.teal, fill: true) {
            if let uri = viewModel.otpauthUri, let url = URL(string: uri) {
                openURL(url) { accepted in if !accepted { noApp = true } }
            } else { noApp = true }
        }
        if noApp {
            Text(l("No authenticator app found. Install Google Authenticator, then come back, or type the key below by hand.",
                   "لا يوجد تطبيق مصادقة. ثبّت Google Authenticator ثم عد، أو اكتب المفتاح بالأسفل يدوياً."))
                .carStyle(.bodyMedium, color: CarColors.orangeDark)
        }
        GlassCard(padding: 14, spacing: 6) {
            Text(l("Or type this key in the app", "أو اكتب هذا المفتاح في التطبيق")).carStyle(.labelMedium, color: CarColors.textSecondary)
            HStack {
                Text(grouped).font(.system(size: 15, weight: .bold, design: .monospaced)).foregroundStyle(CarColors.navy)
                Spacer()
                GhostButton(l("Copy", "نسخ"), icon: "doc.on.doc") { copyToClipboard(viewModel.secret ?? "") }
            }
        }
        Text(l("2. Type the 6-digit code it shows", "٢. اكتب الرمز المكوّن من ٦ أرقام")).carStyle(.titleMedium, color: CarColors.navy)
        SoftField(label: l("6-digit code", "رمز من ٦ أرقام"), value: Binding(get: { viewModel.code }, set: { viewModel.onCode($0) }), icon: "number", keyboard: .number)
    }

    @ViewBuilder private var recoveryStep: some View {
        Text(l("Save your recovery codes", "احفظ رموز الاسترداد")).carStyle(.headlineSmall, color: CarColors.navy)
        Text(l("If you lose this phone, each code lets you sign in once. They are shown only now - write them down or keep them somewhere safe.",
               "إذا فقدت هذا الهاتف، كل رمز يتيح لك الدخول مرة واحدة. تظهر الآن فقط، اكتبها أو احفظها في مكان آمن."))
            .carStyle(.bodyMedium, color: CarColors.textSecondary)
        GlassCard(spacing: 10) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(viewModel.recoveryCodes, id: \.self) { c in
                    Text(c).font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(CarColors.navy)
                }
            }
            GhostButton(l("Copy all", "نسخ الكل"), icon: "doc.on.doc", fill: true) {
                copyToClipboard(viewModel.recoveryCodes.joined(separator: "\n"))
            }
        }
        HStack(spacing: 10) {
            Button { viewModel.savedCodes.toggle() } label: {
                Image(systemName: viewModel.savedCodes ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22)).foregroundStyle(viewModel.savedCodes ? CarColors.teal : CarColors.outline)
            }
            Text(l("I saved them somewhere safe", "حفظتها في مكان آمن")).carStyle(.bodyMedium, color: CarColors.navyInk)
        }
    }
}

func copyToClipboard(_ text: String) {
    #if os(iOS)
    UIPasteboard.general.string = text
    #endif
}
