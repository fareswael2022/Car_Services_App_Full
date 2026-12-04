import SwiftUI

/* ============================================================================================
 * GarageOS mobile UI kit - SwiftUI port of Android Car_Ui_Kit.kt (same look):
 * paper background with soft teal / amber glows, glass cards with hairline borders,
 * "invisible" icons (thin glyph in a hairline ring), floating capsule navigation.
 * Icons are SF Symbols names (Android Material icon -> closest SF Symbol).
 * ========================================================================================== */

/* ------------------------------------------------------------------------- paper background */

/// Paper background with two soft radial glows.
struct PaperBackground: View {
    var dark: Bool = false

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(dark ? CarColors.navy : CarColors.background))
            let tealCenter = CGPoint(x: size.width * 1.05, y: size.height * 0.02)
            let tealR = size.width * 0.85
            ctx.fill(
                Path(ellipseIn: CGRect(x: tealCenter.x - tealR, y: tealCenter.y - tealR, width: tealR * 2, height: tealR * 2)),
                with: .radialGradient(Gradient(colors: [CarColors.teal.opacity(dark ? 0.35 : 0.10), .clear]), center: tealCenter, startRadius: 0, endRadius: tealR)
            )
            let amberCenter = CGPoint(x: -size.width * 0.1, y: size.height * 0.75)
            let amberR = size.width * 0.8
            ctx.fill(
                Path(ellipseIn: CGRect(x: amberCenter.x - amberR, y: amberCenter.y - amberR, width: amberR * 2, height: amberR * 2)),
                with: .radialGradient(Gradient(colors: [CarColors.amber.opacity(dark ? 0.18 : 0.08), .clear]), center: amberCenter, startRadius: 0, endRadius: amberR)
            )
        }
        .ignoresSafeArea()
    }
}

extension View {
    func paperBackground(dark: Bool = false) -> some View { background(PaperBackground(dark: dark)) }

    /// Tap without highlight: interaction stays "invisible", feedback comes from motion.
    func softClick(_ action: @escaping () -> Void) -> some View {
        contentShape(Rectangle()).onTapGesture(perform: action)
    }

    /// Conditional modifier helper.
    @ViewBuilder func `if`<V: View>(_ condition: Bool, transform: (Self) -> V) -> some View {
        if condition { transform(self) } else { self }
    }
}

/// Button style that only scales a little on press (no grey highlight box).
struct PressScaleStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/* ------------------------------------------------------------------------------ page scaffold */

/// Standard screen: transparent top bar under the status bar, then a scrolling column with 14 pt spacing.
/// Bottom padding leaves room for the floating navigation capsule (or the given bottom bar).
struct CarPage<Content: View, Actions: View, BottomBar: View>: View {
    let title: String
    var subtitle: String? = nil
    var onBack: (() -> Void)? = nil
    var dark: Bool = false
    @ViewBuilder var actions: () -> Actions
    var bottomBar: (() -> BottomBar)?
    @ViewBuilder var content: () -> Content

    @State private var barHeight: CGFloat = 0

    init(
        title: String,
        subtitle: String? = nil,
        onBack: (() -> Void)? = nil,
        dark: Bool = false,
        @ViewBuilder actions: @escaping () -> Actions,
        @ViewBuilder bottomBar: @escaping () -> BottomBar,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.dark = dark
        self.actions = actions
        self.bottomBar = bottomBar
        self.content = content
    }

    private init(
        title: String,
        subtitle: String?,
        onBack: (() -> Void)?,
        dark: Bool,
        @ViewBuilder actions: @escaping () -> Actions,
        noBottomBar: Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.dark = dark
        self.actions = actions
        self.bottomBar = nil
        self.content = content
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            PaperBackground(dark: dark)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    if let onBack {
                        GlassIconButton(icon: "arrow.backward", description: l("Back", "رجوع"), dark: dark, action: onBack)
                        Spacer().frame(width: 10)
                    } else {
                        Spacer().frame(width: 8)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        if let subtitle {
                            Text(subtitle).carStyle(.labelMedium, color: dark ? CarColors.tealGlow : CarColors.teal).lineLimit(1)
                        }
                        Text(title).carStyle(.headlineSmall, color: dark ? .white : CarColors.navy).lineLimit(1).truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) { actions() }
                }
                .padding(.leading, 12).padding(.trailing, 12).padding(.top, 6).padding(.bottom, 4)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) { content() }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, bottomBar != nil ? barHeight + 16 : 130)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            if let bottomBar {
                bottomBar()
                    .frame(maxWidth: .infinity)
                    .background(GeometryReader { g in Color.clear.preference(key: BarHeightKey.self, value: g.size.height) })
            }
        }
        .onPreferenceChange(BarHeightKey.self) { barHeight = $0 }
    }
}

private struct BarHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

extension CarPage where BottomBar == EmptyView {
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil, dark: Bool = false,
         @ViewBuilder actions: @escaping () -> Actions, @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, subtitle: subtitle, onBack: onBack, dark: dark, actions: actions, noBottomBar: (), content: content)
    }
}

extension CarPage where Actions == EmptyView {
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil, dark: Bool = false,
         @ViewBuilder bottomBar: @escaping () -> BottomBar, @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, subtitle: subtitle, onBack: onBack, dark: dark, actions: { EmptyView() }, bottomBar: bottomBar, content: content)
    }
}

extension CarPage where Actions == EmptyView, BottomBar == EmptyView {
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil, dark: Bool = false,
         @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, subtitle: subtitle, onBack: onBack, dark: dark, actions: { EmptyView() }, noBottomBar: (), content: content)
    }
}

/// Round glass button for top bars.
struct GlassIconButton: View {
    let icon: String
    var description: String = ""
    var dark: Bool = false
    var badge: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(dark ? Color.white.opacity(0.08) : Color.white.opacity(0.75))
                    .overlay(Circle().stroke(dark ? Color.white.opacity(0.12) : CarColors.hairline, lineWidth: 1))
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(dark ? .white : CarColors.navy)
                            .flipsForRightToLeftLayoutDirection(true)
                    )
                if badge {
                    Circle().fill(CarColors.orange).frame(width: 8, height: 8)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        .padding(10)
                }
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(PressScaleStyle(scale: 0.92))
        .accessibilityLabel(description)
    }
}

/* ----------------------------------------------------------------------------------- surfaces */

/// Glass card: translucent white, hairline border, very soft shadow.
struct GlassCard<Content: View>: View {
    var padding: CGFloat = 18
    var spacing: CGFloat = 0
    var onClick: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CarShapes.glassCard, style: .continuous)
        let card = VStack(alignment: .leading, spacing: spacing) { content() }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(Color.white.opacity(0.92)))
            .overlay(shape.stroke(CarColors.hairline, lineWidth: 1))
            .clipShape(shape)
            .shadow(color: CarColors.navy.opacity(0.08), radius: 12, x: 0, y: 6)
        if let onClick {
            Button(action: onClick) { card }.buttonStyle(PressScaleStyle())
        } else {
            card
        }
    }
}

/// Deep navy hero card with a teal glow, like the website hero.
struct NavyCard<Content: View>: View {
    var onClick: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CarShapes.glassCard, style: .continuous)
        let card = VStack(alignment: .leading, spacing: 0) { content() }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Canvas { ctx, size in
                    ctx.fill(Path(CGRect(origin: .zero, size: size)),
                             with: .linearGradient(Gradient(colors: [CarColors.navy, CarColors.navyDeep]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
                    let r = size.width * 0.7
                    let c = CGPoint(x: size.width, y: 0)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                             with: .radialGradient(Gradient(colors: [CarColors.teal.opacity(0.45), .clear]), center: c, startRadius: 0, endRadius: r))
                }
            )
            .clipShape(shape)
            .shadow(color: CarColors.navy.opacity(0.4), radius: 16, x: 0, y: 10)
        if let onClick {
            Button(action: onClick) { card }.buttonStyle(PressScaleStyle())
        } else {
            card
        }
    }
}

/* -------------------------------------------------------------------------------------- icons */

/// "Invisible" icon: thin glyph inside a hairline ring with a faint inner glow - no solid tile.
struct Glyph: View {
    let icon: String
    var size: CGFloat = 42
    var dark: Bool = false
    var active: Bool = false
    var tint: Color? = nil

    var body: some View {
        let ring: Color = {
            switch (active, dark) {
            case (true, true): CarColors.amber.opacity(0.7)
            case (true, false): CarColors.teal.opacity(0.55)
            case (false, true): Color.white.opacity(0.16)
            case (false, false): CarColors.navy.opacity(0.10)
            }
        }()
        let color: Color = tint ?? {
            switch (active, dark) {
            case (true, true): CarColors.amber
            case (true, false): CarColors.navy
            case (false, true): CarColors.tealGlow
            case (false, false): CarColors.teal
            }
        }()
        ZStack {
            Circle().fill(
                RadialGradient(colors: [color.opacity(0.14), .clear], center: UnitPoint(x: 0.3, y: 0.25), startRadius: 0, endRadius: size * 0.7)
            )
            Circle().stroke(ring, lineWidth: 1)
            Image(systemName: icon)
                .font(.system(size: size * 0.40, weight: .light))
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
        .animation(.easeInOut(duration: 0.2), value: active)
    }
}

struct Avatar: View {
    let name: String
    var size: CGFloat = 44
    var tone: Color = CarColors.teal

    var initials: String {
        name.split(separator: " ").filter { !$0.isEmpty }.prefix(2).map { String($0.prefix(1)) }.joined().uppercased()
    }

    var body: some View {
        Circle()
            .fill(tone.opacity(0.10))
            .overlay(Circle().stroke(tone.opacity(0.25), lineWidth: 1))
            .overlay(Text(initials).font(.system(size: size * 0.34, weight: .bold)).foregroundStyle(tone))
            .frame(width: size, height: size)
    }
}

/* ------------------------------------------------------------------------------------ text bits */

struct SectionTitle: View {
    let text: String
    var action: String? = nil
    var onAction: () -> Void = {}

    var body: some View {
        HStack {
            Text(text.uppercased(with: Locale(identifier: "en")))
                .font(.system(size: 12, weight: .semibold)).tracking(1.4)
                .foregroundStyle(CarColors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let action {
                Text(action).carStyle(.labelMedium, color: CarColors.teal).padding(4).softClick(onAction)
            }
        }
        .padding(.top, 6)
    }
}

/// Small rounded status label.
struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).carStyle(.labelMedium, color: color).lineLimit(1)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.10)))
    }
}

struct KeyValue: View {
    let label: String
    let value: String
    var strong: Bool = false
    var valueColor: Color = CarColors.navyInk

    var body: some View {
        HStack {
            Text(label).carStyle(.bodyMedium, color: CarColors.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
            Text(value).carStyle(strong ? .titleMedium : .bodyMedium, color: valueColor, weight: strong ? .heavy : .semibold)
        }
        .padding(.vertical, 5)
    }
}

struct HairDivider: View {
    var body: some View {
        Rectangle().fill(CarColors.hairline).frame(height: 1).frame(maxWidth: .infinity).padding(.vertical, 6)
    }
}

/* --------------------------------------------------------------------------------------- rows */

/// List row: glyph or avatar, title, subtitle and an optional trailing view (chevron by default).
struct CarRow<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var avatar: String? = nil
    var onClick: (() -> Void)? = nil
    var trailing: (() -> Trailing)?

    init(_ title: String, subtitle: String? = nil, icon: String? = nil, avatar: String? = nil,
         onClick: (() -> Void)? = nil, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title; self.subtitle = subtitle; self.icon = icon; self.avatar = avatar
        self.onClick = onClick; self.trailing = trailing
    }

    var body: some View {
        let row = HStack(spacing: 0) {
            if let avatar { Avatar(name: avatar) } else if let icon { Glyph(icon: icon) }
            if avatar != nil || icon != nil { Spacer().frame(width: 12) }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).carStyle(.titleMedium, color: CarColors.navyInk).lineLimit(1).truncationMode(.tail)
                if let subtitle {
                    Text(subtitle).carStyle(.bodyMedium, color: CarColors.textSecondary).lineLimit(2).truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let trailing {
                trailing()
            } else if onClick != nil {
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .medium)).foregroundStyle(CarColors.outline)
            }
        }
        .padding(.vertical, 8).padding(.horizontal, 4)
        .contentShape(RoundedRectangle(cornerRadius: 18))
        if let onClick {
            Button(action: onClick) { row }.buttonStyle(PressScaleStyle(scale: 0.98))
        } else {
            row
        }
    }
}

extension CarRow where Trailing == EmptyView {
    init(_ title: String, subtitle: String? = nil, icon: String? = nil, avatar: String? = nil, onClick: (() -> Void)? = nil) {
        self.title = title; self.subtitle = subtitle; self.icon = icon; self.avatar = avatar
        self.onClick = onClick; self.trailing = nil
    }
}

/// Teal switch matching the Android SwitchDefaults colours.
struct CarSwitch: View {
    @Binding var isOn: Bool
    var body: some View {
        Toggle("", isOn: $isOn).labelsHidden().tint(CarColors.teal)
    }
}

/// Switch row with its own local state (UI-only toggles).
struct ToggleRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    @State private var on: Bool

    init(_ title: String, subtitle: String? = nil, icon: String? = nil, initial: Bool = true) {
        self.title = title; self.subtitle = subtitle; self.icon = icon
        _on = State(initialValue: initial)
    }

    var body: some View {
        CarRow(title, subtitle: subtitle, icon: icon, onClick: { on.toggle() }) { CarSwitch(isOn: $on) }
    }
}

/// Controlled switch row: the value lives in the caller's state (e.g. a form or the server).
struct BoundToggleRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    let checked: Bool
    let onCheckedChange: (Bool) -> Void

    var body: some View {
        CarRow(title, subtitle: subtitle, icon: icon, onClick: { onCheckedChange(!checked) }) {
            CarSwitch(isOn: Binding(get: { checked }, set: { onCheckedChange($0) }))
        }
    }
}

/* ------------------------------------------------------------------------------------ buttons */

struct CarButton: View {
    let text: String
    var icon: String? = nil
    var tone: Color = CarColors.navy
    var enabled: Bool = true
    let action: () -> Void

    init(_ text: String, icon: String? = nil, tone: Color = CarColors.navy, enabled: Bool = true, action: @escaping () -> Void) {
        self.text = text; self.icon = icon; self.tone = tone; self.enabled = enabled; self.action = action
    }

    var body: some View {
        let fg: Color = tone == CarColors.amber ? CarColors.navy : .white
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { Image(systemName: icon).font(.system(size: 17, weight: .regular)) }
                Text(text).carStyle(.titleMedium, color: fg)
            }
            .foregroundStyle(fg)
            .frame(maxWidth: .infinity).frame(height: 56)
            .background(RoundedRectangle(cornerRadius: CarShapes.button, style: .continuous).fill(enabled ? tone : tone.opacity(0.35)))
            .shadow(color: enabled ? tone.opacity(0.5) : .clear, radius: 10, x: 0, y: 6)
            .animation(.easeInOut(duration: 0.2), value: enabled)
        }
        .buttonStyle(PressScaleStyle())
        .disabled(!enabled)
    }
}

struct GhostButton: View {
    let text: String
    var icon: String? = nil
    var color: Color = CarColors.navy
    var fill: Bool = false
    let action: () -> Void

    init(_ text: String, icon: String? = nil, color: Color = CarColors.navy, fill: Bool = false, action: @escaping () -> Void) {
        self.text = text; self.icon = icon; self.color = color; self.fill = fill; self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 15)) }
                Text(text).carStyle(.titleMedium, color: color, size: 15).lineLimit(1)
            }
            .foregroundStyle(color)
            .padding(.horizontal, 18)
            .frame(height: 52)
            .frame(maxWidth: fill ? .infinity : nil)
            .overlay(RoundedRectangle(cornerRadius: CarShapes.button, style: .continuous).stroke(color.opacity(0.18), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: CarShapes.button))
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Bottom action area that floats over content (checkout totals, wizard buttons).
struct FloatingActionBar<Content: View>: View {
    var dark: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        let base = dark ? CarColors.navyDeep : CarColors.background
        VStack(spacing: 10) { content() }
            .padding(.horizontal, 16).padding(.top, 28).padding(.bottom, 22)
            .background(
                LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: base.opacity(0.96), location: 0.35),
                    .init(color: base, location: 1),
                ], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
            )
    }
}

/* ------------------------------------------------------------------------------------- inputs */

enum CarKeyboard { case text, number, decimal, phone, email, password }

/// Soft text field: label above, pill surface, focus ring in teal.
struct SoftField: View {
    let label: String
    @Binding var value: String
    var icon: String? = nil
    var placeholder: String = ""
    var singleLine: Bool = true
    var isPassword: Bool = false
    var keyboard: CarKeyboard = .text

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).carStyle(.labelMedium, color: CarColors.textTertiary).padding(.leading, 4).padding(.bottom, 6)
            HStack(alignment: singleLine ? .center : .top, spacing: 10) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 17)).foregroundStyle(focused ? CarColors.teal : CarColors.outline).frame(width: 20)
                }
                field
                    .font(.system(size: 16))
                    .foregroundStyle(CarColors.navyInk)
                    .tint(CarColors.teal)
                    .focused($focused)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(minHeight: 54)
            .background(RoundedRectangle(cornerRadius: CarShapes.button, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: CarShapes.button, style: .continuous).stroke(focused ? CarColors.teal.opacity(0.6) : CarColors.hairline, lineWidth: 1))
            .animation(.easeInOut(duration: 0.15), value: focused)
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var field: some View {
        let prompt = Text(placeholder).foregroundColor(CarColors.outline)
        if isPassword || keyboard == .password {
            SecureField("", text: $value, prompt: prompt)
                .carKeyboard(.password)
        } else if singleLine {
            TextField("", text: $value, prompt: prompt)
                .carKeyboard(keyboard)
        } else {
            TextField("", text: $value, prompt: prompt, axis: .vertical)
                .lineLimit(3...8)
                .carKeyboard(keyboard)
        }
    }
}

extension View {
    /// Keyboard type + autocapitalisation for our field kinds (no-ops outside iOS).
    @ViewBuilder func carKeyboard(_ kind: CarKeyboard) -> some View {
        #if os(iOS)
        switch kind {
        case .text: self
        case .number: self.keyboardType(.numberPad)
        case .decimal: self.keyboardType(.decimalPad)
        case .phone: self.keyboardType(.phonePad).textContentType(.telephoneNumber)
        case .email: self.keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
        case .password: self.textInputAutocapitalization(.never).autocorrectionDisabled().textContentType(.password)
        }
        #else
        self
        #endif
    }
}

/// Creative dropdown: the field morphs open into an inline glass panel (spring), the selected option
/// carries a teal wash + check. No popup window, so it never fights the keyboard.
struct CarDropdown<T: Hashable>: View {
    let label: String
    let options: [T]
    let selected: T?
    let onSelect: (T) -> Void
    let display: (T) -> String
    var icon: String? = nil
    var hint: ((T) -> String)? = nil

    @State private var open = false

    var body: some View {
        let corner: CGFloat = open ? 24 : 18
        VStack(alignment: .leading, spacing: 0) {
            Text(label).carStyle(.labelMedium, color: CarColors.textTertiary).padding(.leading, 4).padding(.bottom, 6)
            VStack(spacing: 0) {
                Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { open.toggle() } } label: {
                    HStack(spacing: 10) {
                        if let icon { Image(systemName: icon).font(.system(size: 17)).foregroundStyle(open ? CarColors.teal : CarColors.outline) }
                        Text(selected.map(display) ?? "—")
                            .carStyle(.bodyLarge, color: selected == nil ? CarColors.outline : CarColors.navyInk)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.down").font(.system(size: 14, weight: .medium)).foregroundStyle(CarColors.textSecondary)
                            .rotationEffect(.degrees(open ? 180 : 0))
                    }
                    .padding(.horizontal, 16).frame(height: 54).contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if open {
                    VStack(spacing: 0) {
                        HairDivider().padding(.horizontal, 8)
                        ForEach(options, id: \.self) { option in
                            let isSelected = option == selected
                            Button {
                                onSelect(option)
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { open = false }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(display(option)).carStyle(.bodyLarge, color: isSelected ? CarColors.teal : CarColors.navyInk, weight: isSelected ? .semibold : .regular)
                                        if let hint { Text(hint(option)).carStyle(.labelMedium, color: CarColors.textSecondary) }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    if isSelected { Image(systemName: "checkmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(CarColors.teal) }
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(isSelected ? CarColors.teal.opacity(0.08) : .clear))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 8).padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .background(RoundedRectangle(cornerRadius: corner, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous).stroke(open ? CarColors.teal.opacity(0.55) : CarColors.hairline, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .shadow(color: open ? CarColors.navy.opacity(0.18) : .clear, radius: 14, x: 0, y: 8)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Animated pill filter row (website hover-pill feel).
struct PillTabs: View {
    let options: [String]
    let selected: Int
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, text in
                    let active = i == selected
                    Text(text)
                        .font(.system(size: 13, weight: .semibold)).tracking(0.2)
                        .foregroundStyle(active ? Color.white : CarColors.textTertiary)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(Capsule().fill(active ? CarColors.navy : Color.white.opacity(0.7)))
                        .overlay(Capsule().stroke(active ? Color.clear : CarColors.hairline, lineWidth: 1))
                        .softClick { withAnimation(.easeInOut(duration: 0.2)) { onSelect(i) } }
                }
            }
        }
    }
}

/// Segmented control with a sliding thumb.
struct SegmentedTabs: View {
    let options: [String]
    let selected: Int
    let onSelect: (Int) -> Void
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, text in
                let active = i == selected
                ZStack {
                    if active {
                        Capsule().fill(Color.white)
                            .shadow(color: CarColors.navy.opacity(0.2), radius: 4, x: 0, y: 2)
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                    Text(text).font(.system(size: 13, weight: .semibold)).tracking(0.2)
                        .foregroundStyle(active ? CarColors.navy : CarColors.textSecondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity).frame(height: 40)
                .softClick { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { onSelect(i) } }
            }
        }
        .padding(4)
        .background(Capsule().fill(CarColors.navy.opacity(0.05)))
    }
}

/* ------------------------------------------------------------------------------------- stats */

struct StatTile: View {
    let value: String
    let label: String
    let icon: String
    var accent: Color = CarColors.teal
    var delta: String? = nil

    var body: some View {
        GlassCard(padding: 16) {
            HStack {
                Glyph(icon: icon, size: 36, tint: accent)
                Spacer()
                if let delta {
                    Text(delta).carStyle(.labelMedium, color: delta.hasPrefix("-") ? CarColors.orange : CarColors.teal)
                }
            }
            Spacer().frame(height: 12)
            Text(value).carStyle(.headlineSmall, color: CarColors.navy, size: 24).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).carStyle(.labelMedium, color: CarColors.textSecondary).lineLimit(1).truncationMode(.tail)
        }
    }
}

/* -------------------------------------------------------------------------------------- plate */

private let arabicDigits = Array("٠١٢٣٤٥٦٧٨٩")

/// "34567" -> "٣٤٥٦٧"
func toArabicDigits(_ latin: String) -> String {
    String(latin.map { c in
        if let d = c.wholeNumberValue, c.isASCII { return arabicDigits[d] }
        return c
    })
}

/// Kuwaiti private-car plate: white plate, "الكويت / KUWAIT" strip with the flag colours on the left,
/// then the code and the plate number - each in Arabic-Indic digits on top and English digits below.
/// The plate itself is always laid out left-to-right (it is a physical object).
struct KuwaitPlate: View {
    let code: String
    let number: String
    var scale: CGFloat = 1

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 9 * scale, style: .continuous)
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("الكويت").font(.system(size: 9 * scale, weight: .bold)).foregroundStyle(CarColors.navyInk)
                Text("KUWAIT").font(.system(size: 7.5 * scale, weight: .bold)).tracking(0.5 * scale).foregroundStyle(CarColors.navyInk)
                HStack(spacing: 0) {
                    Rectangle().fill(Color(hex: 0x007A3D))
                    Rectangle().fill(Color.white)
                    Rectangle().fill(Color(hex: 0xCE1126))
                    Rectangle().fill(Color.black).frame(width: 3 * scale)
                }
                .frame(width: 30 * scale, height: 3 * scale)
                .padding(.top, 3 * scale)
            }
            .padding(.horizontal, 6 * scale)
            .frame(maxHeight: .infinity)
            .background(Color(hex: 0xEEF3F8))

            PlateCell(digits: code, scale: scale).padding(.horizontal, 8 * scale)
            Rectangle().fill(CarColors.navyInk.opacity(0.85)).frame(width: 2 * scale, height: 62 * scale * 0.78)
            PlateCell(digits: number, scale: scale).frame(maxWidth: .infinity)
        }
        .frame(width: 210 * scale, height: 62 * scale)
        .background(Color.white)
        .clipShape(shape)
        .overlay(shape.stroke(CarColors.navyInk, lineWidth: 2 * scale))
        .environment(\.layoutDirection, .leftToRight)
    }
}

private struct PlateCell: View {
    let digits: String
    let scale: CGFloat
    var body: some View {
        VStack(spacing: 0) {
            Text(toArabicDigits(digits)).font(.system(size: 21 * scale, weight: .black)).foregroundStyle(CarColors.navyInk)
            Text(digits).font(.system(size: 13 * scale, weight: .bold)).tracking(1.2 * scale).foregroundStyle(CarColors.navyInk)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

/* -------------------------------------------------------------------------------------- misc */

/// Wizard progress (Android `Stepper`; renamed to avoid clashing with SwiftUI.Stepper).
struct CarStepper: View {
    let steps: Int
    let current: Int

    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 6
            let units = CGFloat(steps) + 1 // current step is twice as wide
            let unit = max(0, (geo.size.width - gap * CGFloat(max(steps - 1, 0))) / units)
            HStack(spacing: gap) {
                ForEach(0..<steps, id: \.self) { i in
                    Capsule()
                        .fill(i <= current ? CarColors.teal : CarColors.navy.opacity(0.08))
                        .frame(width: i == current ? unit * 2 : unit, height: 5)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: current)
        }
        .frame(height: 5)
    }
}

struct EmptyHint: View {
    let text: String
    let icon: String

    var body: some View {
        VStack(spacing: 12) {
            Glyph(icon: icon, size: 64)
            Text(text).carStyle(.bodyMedium, color: CarColors.textSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

/// Small badge used inside rows: "+12%", "3", etc.
struct CountBadge: View {
    let text: String
    var color: Color = CarColors.orange

    var body: some View {
        Text(text).carStyle(.labelMedium, color: .white)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(color))
    }
}

/// Bold numbers (Android `NumberStyle`).
extension View {
    func numberStyle(size: CGFloat, color: Color = CarColors.navy) -> some View {
        font(.system(size: size, weight: .heavy)).tracking(-0.5).foregroundStyle(color)
    }
}

/// Indeterminate linear progress in the brand colour.
struct CarLinearProgress: View {
    var body: some View {
        ProgressView().progressViewStyle(.linear).tint(CarColors.teal).frame(maxWidth: .infinity)
    }
}
