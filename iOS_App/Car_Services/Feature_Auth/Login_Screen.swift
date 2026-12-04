import SwiftUI

/// 01 - Sign in. Night service bay: animated neon car outline scanned by a sweeping laser beam,
/// spinning wheels, moving road, frosted glass form card, and time-of-day greeting.
struct LoginScreen: View {
    @State var viewModel: LoginViewModel
    let stationName: String
    let onSignedIn: () -> Void
    let onStationChanged: () -> Void
    let onNeedsSetup: () -> Void

    @State private var shown = false

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5...11: return l("Good morning", "صباح الخير")
        case 12...16: return l("Good afternoon", "مساء الخير")
        default: return l("Good evening", "مساء النور")
        }
    }

    var body: some View {
        Group {
            if viewModel.mfaToken != nil {
                CodeStepView(viewModel: viewModel, stationName: stationName)
            } else {
                mainLogin
            }
        }
        .onChange(of: viewModel.signedIn) { _, ok in if ok { onSignedIn() } }
        .onChange(of: viewModel.needsSetup) { _, needs in
            if needs { viewModel.setupHandled(); onNeedsSetup() }
        }
    }

    private var mainLogin: some View {
        let lang = LanguageState.shared.language
        return ZStack {
            AuroraBackground()
            VStack(spacing: 0) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 8) {
                        BrandMark()
                        HStack(spacing: 6) {
                            Circle().fill(CarColors.tealGlow).frame(width: 6, height: 6)
                            Text("\(tr("station")) · \(stationName)")
                                .carStyle(.labelMedium, color: CarColors.tealGlow).lineLimit(1)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    Spacer()
                    LanguageToggle(language: lang) { viewModel.setLanguage($0.code) }
                }
                .padding(.horizontal, 20).padding(.vertical, 16)

                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting.uppercased())
                        .font(.system(size: 13, weight: .semibold)).tracking(2)
                        .foregroundStyle(CarColors.amber)
                    Text(tr("welcome_back")).carStyle(.displaySmall, color: .white, weight: .heavy)
                    Text(tr("signin_subtitle")).carStyle(.bodyMedium, color: CarColors.onNavyMuted)
                    ScanningCarView()
                        .aspectRatio(2.5, contentMode: .fit)
                        .padding(.top, 18)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .padding(.horizontal, 24)

                VStack(spacing: 14) {
                    GlassLoginField(value: $viewModel.username, label: tr("username"), icon: "person")
                    GlassLoginField(value: $viewModel.password, label: tr("password"), icon: "lock", isPassword: true) {
                        viewModel.signIn()
                    }
                    if let err = authErrorText(viewModel.errorCode, arabic: lang == .arabic) {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle").foregroundStyle(CarColors.amber)
                            Text(err).carStyle(.bodyMedium, color: CarColors.orangeLight)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(CarColors.orange.opacity(0.16)))
                    }
                    IgnitionButton(text: tr("sign_in"), loading: viewModel.loading) { viewModel.signIn() }
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "faceid").font(.system(size: 16)).foregroundStyle(CarColors.tealGlow.opacity(0.55))
                            Text(tr("unlock_face")).font(.system(size: 13, weight: .semibold)).foregroundStyle(CarColors.tealGlow.opacity(0.55))
                            Text(l("soon", "قريباً")).font(.system(size: 11, weight: .medium)).foregroundStyle(CarColors.amber.opacity(0.8))
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .overlay(Capsule().stroke(CarColors.tealGlow.opacity(0.25), lineWidth: 1))
                        Spacer()
                        Button {
                            viewModel.changeStation(); onStationChanged()
                        } label: {
                            Text(tr("change_station")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.white.opacity(0.85))
                        }
                    }
                    Text(l("Demo: owner / karim.adel / accountant · Demo@1234", "تجريبي: owner / karim.adel / accountant · Demo@1234"))
                        .font(.system(size: 11)).foregroundStyle(CarColors.onNavyMuted.opacity(0.75))
                }
                .padding(.horizontal, 20).padding(.vertical, 22)
                .background(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(LinearGradient(colors: [Color.white.opacity(0.12), Color.white.opacity(0.05)], startPoint: .top, endPoint: .bottom))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(LinearGradient(colors: [Color.white.opacity(0.30), Color.white.opacity(0.06)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
                )
                .padding(.horizontal, 16).padding(.bottom, 12)
                .offset(y: shown ? 0 : 120)
                .opacity(shown ? 1 : 0)
                .animation(.easeOut(duration: 0.75), value: shown)
            }
        }
        .onAppear { shown = true }
    }
}

/// Deep navy with two slowly drifting glows (teal and amber) + faint floor grid.
private struct AuroraBackground: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let drift = (sin(t * 0.45) + 1) / 2
            Canvas { ctx, size in
                ctx.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(Gradient(colors: [Color(hex: 0x061528), CarColors.navy, CarColors.navyDeep]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height))
                )
                let c1 = CGPoint(x: size.width * (0.15 + 0.5 * drift), y: size.height * 0.22)
                let r1 = size.width * 0.8
                ctx.fill(Path(ellipseIn: CGRect(x: c1.x - r1, y: c1.y - r1, width: r1 * 2, height: r1 * 2)),
                         with: .radialGradient(Gradient(colors: [CarColors.teal.opacity(0.45), .clear]), center: c1, startRadius: 0, endRadius: r1))
                let c2 = CGPoint(x: size.width * (0.95 - 0.4 * drift), y: size.height * 0.55)
                let r2 = size.width * 0.6
                ctx.fill(Path(ellipseIn: CGRect(x: c2.x - r2, y: c2.y - r2, width: r2 * 2, height: r2 * 2)),
                         with: .radialGradient(Gradient(colors: [CarColors.amber.opacity(0.20), .clear]), center: c2, startRadius: 0, endRadius: r2))
                var x: CGFloat = 0
                while x < size.width {
                    var line = Path(); line.move(to: CGPoint(x: x, y: 0)); line.addLine(to: CGPoint(x: x, y: size.height))
                    ctx.stroke(line, with: .color(Color.white.opacity(0.025)), lineWidth: 1)
                    x += 28
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// Side-on neon car outline with spinning spoked wheels, moving road dashes, and sweeping teal scan beam.
private struct ScanningCarView: View {
    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let scan = -0.1 + 1.2 * ((sin(t * 2.2) + 1) / 2)
            let spin = (t.truncatingRemainder(dividingBy: 1.4) / 1.4) * 2 * .pi
            let road = t.truncatingRemainder(dividingBy: 0.9) / 0.9
            let glow = 0.55 + 0.45 * ((sin(t * 4.5) + 1) / 2)

            Canvas { ctx, size in
                let w = size.width, h = size.height
                let carW = w * 0.86, ox = (w - carW) / 2, carH = h * 0.78
                func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * carW, y: y * carH) }
                let r = carW * 0.075
                let front = p(0.78, 0.78), rear = p(0.22, 0.78)

                var body = Path()
                body.move(to: p(0.04, 0.78))
                body.addLine(to: p(0.03, 0.60))
                body.addLine(to: p(0.09, 0.50))
                body.addLine(to: p(0.28, 0.46))
                body.addCurve(to: p(0.42, 0.25), control1: p(0.33, 0.36), control2: p(0.36, 0.27))
                body.addLine(to: p(0.60, 0.24))
                body.addCurve(to: p(0.75, 0.44), control1: p(0.66, 0.27), control2: p(0.71, 0.38))
                body.addLine(to: p(0.92, 0.50))
                body.addQuadCurve(to: p(0.97, 0.66), control: p(0.98, 0.54))
                body.addLine(to: p(0.97, 0.78))
                body.addLine(to: CGPoint(x: front.x + r * 1.15, y: front.y))
                body.addArc(center: front, radius: r * 1.15, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
                body.addLine(to: CGPoint(x: rear.x + r * 1.15, y: rear.y))
                body.addArc(center: rear, radius: r * 1.15, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
                body.closeSubpath()

                var windows = Path()
                windows.move(to: p(0.31, 0.46))
                windows.addCurve(to: p(0.43, 0.29), control1: p(0.35, 0.37), control2: p(0.38, 0.30))
                windows.addLine(to: p(0.59, 0.28))
                windows.addCurve(to: p(0.71, 0.45), control1: p(0.64, 0.31), control2: p(0.68, 0.39))
                windows.closeSubpath()
                windows.move(to: p(0.51, 0.28)); windows.addLine(to: p(0.51, 0.46))
                windows.move(to: p(0.12, 0.60)); windows.addLine(to: p(0.90, 0.60))

                var c = ctx
                if layoutDirection == .rightToLeft {
                    c.translateBy(x: w, y: 0); c.scaleBy(x: -1, y: 1)
                }

                // road + moving dashes
                let roadY = h * 0.96
                var rLine = Path(); rLine.move(to: CGPoint(x: 0, y: roadY)); rLine.addLine(to: CGPoint(x: w, y: roadY))
                c.stroke(rLine, with: .color(Color.white.opacity(0.12)), lineWidth: 1.5)
                let dash = w / 9
                var dx = -CGFloat(road) * dash
                while dx < w {
                    var dp = Path(); dp.move(to: CGPoint(x: dx, y: roadY + 5)); dp.addLine(to: CGPoint(x: dx + dash * 0.45, y: roadY + 5))
                    c.stroke(dp, with: .color(CarColors.amber.opacity(0.35)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    dx += dash
                }

                // headlights & taillights
                let nose = p(0.96, 0.56)
                let nR = r * 2.2
                c.fill(Path(ellipseIn: CGRect(x: nose.x - nR, y: nose.y - nR, width: nR * 2, height: nR * 2)),
                       with: .radialGradient(Gradient(colors: [CarColors.amber.opacity(0.55 * glow), .clear]), center: nose, startRadius: 0, endRadius: nR))
                c.fill(Path(ellipseIn: CGRect(x: nose.x - r * 0.18, y: nose.y - r * 0.18, width: r * 0.36, height: r * 0.36)), with: .color(CarColors.amber))
                let tail = p(0.04, 0.56)
                let tR = r * 1.2
                c.fill(Path(ellipseIn: CGRect(x: tail.x - tR, y: tail.y - tR, width: tR * 2, height: tR * 2)),
                       with: .radialGradient(Gradient(colors: [CarColors.orange.opacity(0.5 * glow), .clear]), center: tail, startRadius: 0, endRadius: tR))

                // car outline
                c.fill(body, with: .color(Color.white.opacity(0.04)))
                c.stroke(body, with: .color(CarColors.tealGlow.opacity(0.35)), style: StrokeStyle(lineWidth: 2.0, lineJoin: .round))
                c.stroke(windows, with: .color(CarColors.tealGlow.opacity(0.22)), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))

                // scan highlight trail + beam
                let sx = ox + CGFloat(scan) * carW
                var litCtx = c
                litCtx.clip(to: Path(CGRect(x: sx - carW * 0.22, y: 0, width: carW * 0.22, height: h)))
                litCtx.stroke(body, with: .linearGradient(Gradient(colors: [.clear, CarColors.tealGlow]), startPoint: CGPoint(x: sx - carW * 0.22, y: 0), endPoint: CGPoint(x: sx, y: 0)), style: StrokeStyle(lineWidth: 3.2, lineJoin: .round))
                litCtx.stroke(windows, with: .linearGradient(Gradient(colors: [.clear, .white]), startPoint: CGPoint(x: sx - carW * 0.22, y: 0), endPoint: CGPoint(x: sx, y: 0)), style: StrokeStyle(lineWidth: 2.0, lineJoin: .round))

                c.fill(Path(CGRect(x: sx - 28, y: 0, width: 56, height: h * 0.94)),
                       with: .linearGradient(Gradient(colors: [.clear, CarColors.tealGlow.opacity(0.22), .clear]), startPoint: CGPoint(x: sx - 28, y: 0), endPoint: CGPoint(x: sx + 28, y: 0)))
                var beam = Path(); beam.move(to: CGPoint(x: sx, y: h * 0.04)); beam.addLine(to: CGPoint(x: sx, y: h * 0.92))
                c.stroke(beam, with: .color(CarColors.tealGlow), lineWidth: 1.8)

                // wheels
                for center in [front, rear] {
                    let wr = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    c.fill(Path(ellipseIn: wr), with: .color(Color(hex: 0x0A1A2E)))
                    c.stroke(Path(ellipseIn: wr), with: .color(CarColors.tealGlow.opacity(0.7)), lineWidth: 2)
                    let hr = r * 0.28
                    c.stroke(Path(ellipseIn: CGRect(x: center.x - hr, y: center.y - hr, width: hr * 2, height: hr * 2)), with: .color(CarColors.amber.opacity(0.8)), lineWidth: 1.5)
                    for k in 0..<5 {
                        let a = spin + Double(k) * 72.0 * .pi / 180.0
                        var spoke = Path()
                        spoke.move(to: CGPoint(x: center.x + r * 0.3 * cos(a), y: center.y + r * 0.3 * sin(a)))
                        spoke.addLine(to: CGPoint(x: center.x + r * 0.85 * cos(a), y: center.y + r * 0.85 * sin(a)))
                        c.stroke(spoke, with: .color(CarColors.tealGlow.opacity(0.55)), lineWidth: 1.5)
                    }
                }
            }
        }
    }
}

private struct GlassLoginField: View {
    @Binding var value: String
    let label: String
    let icon: String
    var isPassword: Bool = false
    var onDone: (() -> Void)? = nil

    @FocusState private var focused: Bool
    @State private var visible = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).carStyle(.labelMedium, color: CarColors.onNavyMuted).padding(.leading, 4)
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 17))
                    .foregroundStyle(focused ? CarColors.tealGlow : CarColors.onNavyMuted.opacity(0.7))
                    .frame(width: 20)
                Group {
                    if isPassword && !visible {
                        SecureField("", text: $value)
                            .onSubmit { onDone?() }
                            .carKeyboard(.password)
                    } else {
                        TextField("", text: $value)
                            .onSubmit { onDone?() }
                            .carKeyboard(isPassword ? .password : .email)
                    }
                }
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .tint(CarColors.tealGlow)
                .focused($focused)
                if isPassword {
                    Button { visible.toggle() } label: {
                        Image(systemName: visible ? "eye.slash" : "eye")
                            .font(.system(size: 16))
                            .foregroundStyle(CarColors.onNavyMuted.opacity(0.8))
                    }
                }
            }
            .padding(.horizontal, 14).frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: 0x061528).opacity(0.55)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(focused ? CarColors.tealGlow : Color.white.opacity(0.14), lineWidth: focused ? 1.5 : 1))
            .animation(.easeInOut(duration: 0.15), value: focused)
        }
    }
}

/// Sign-in button: teal-to-amber gradient with a moving shine, like a dashboard ignition.
private struct IgnitionButton: View {
    let text: String
    let loading: Bool
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            ZStack {
                LinearGradient(colors: [CarColors.teal, CarColors.tealDark.opacity(0.9), CarColors.amber.opacity(0.85)], startPoint: .leading, endPoint: .trailing)
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let p = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.4) / 2.4
                    GeometryReader { geo in
                        let x = (-0.4 + 1.8 * p) * geo.size.width
                        LinearGradient(colors: [.clear, Color.white.opacity(0.25), .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 120)
                            .offset(x: x - 60)
                    }
                }
                if loading {
                    ProgressView().tint(.white)
                } else {
                    HStack(spacing: 10) {
                        Text(text).carStyle(.titleMedium, color: .white, weight: .bold)
                        Image(systemName: "arrow.forward").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                            .flipsForRightToLeftLayoutDirection(true)
                    }
                }
            }
            .frame(maxWidth: .infinity).frame(height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
        .disabled(loading)
    }
}

/// 01b - 2-step verification: 6-digit code from the authenticator app, or a recovery code.
private struct CodeStepView: View {
    @Bindable var viewModel: LoginViewModel
    let stationName: String

    var body: some View {
        let arabic = isArabic
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    BrandMark()
                    Text("\(tr("station")) · \(stationName)").carStyle(.labelMedium, color: CarColors.tealGlow)
                }
                Spacer()
            }
            .padding(20)

            VStack(alignment: .leading, spacing: 8) {
                Glyph(icon: "shield", size: 64, dark: true, active: true)
                Spacer().frame(height: 8)
                Text(l("2-step verification", "التحقق بخطوتين")).carStyle(.displaySmall, color: CarColors.surface)
                Text(l("Open your authenticator app and type the 6-digit code for this station.", "افتح تطبيق المصادقة واكتب الرمز المكوّن من ٦ أرقام لهذه المحطة."))
                    .carStyle(.bodyMedium, color: CarColors.onNavyMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24).padding(.vertical, 32)

            Spacer()

            VStack(spacing: 14) {
                CarTextField(
                    value: Binding(get: { viewModel.code }, set: { viewModel.onCodeChange($0) }),
                    label: l("Code", "الرمز"),
                    icon: "number",
                    keyboard: .email
                )
                Text(l("Lost your phone? Type one of your recovery codes instead (like ABCD-EF23).", "فقدت هاتفك؟ اكتب أحد رموز الاسترداد بدلاً منه (مثل ABCD-EF23)."))
                    .carStyle(.bodyMedium, color: CarColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let err = authErrorText(viewModel.errorCode, arabic: arabic) {
                    Text(err).carStyle(.bodyMedium, color: CarColors.orangeDark)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                CarPrimaryButton(l("Verify", "تحقق"), loading: viewModel.loading, enabled: viewModel.code.count >= 6) {
                    viewModel.verifyCode()
                }
                Button { viewModel.cancelCode() } label: {
                    Text(l("Back to sign in", "العودة لتسجيل الدخول")).carStyle(.titleMedium, color: CarColors.navy)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 24).padding(.vertical, 28)
            .frame(maxWidth: .infinity)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous)
                    .fill(CarColors.background)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .paperBackground(dark: true)
    }
}
