import SwiftUI

/* ===================================================================================== 02 home */

struct WorkerHomeScreen: View {
    let nav: StationNav
    let userName: String
    let stationName: String
    let repo: StationRepository

    @State private var orders: [OrderSummary] = []
    @State private var counts: [String: Int] = [:]
    @State private var loading = true

    private var greeting: String {
        let first = userName.split(separator: " ").first.map(String.init) ?? ""
        return [l("Good morning", "صباح الخير"), first].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var body: some View {
        let active = (counts["open"] ?? 0) + (counts["in_progress"] ?? 0) + (counts["ready"] ?? 0)
        CarPage(
            title: greeting,
            subtitle: stationName.isEmpty ? l("Your station", "محطتك") : stationName,
            actions: {
                GlassIconButton(icon: "bell", description: l("Notifications", "الإشعارات"), badge: true) {
                    nav.open(.notifications)
                }
            }
        ) {
            ShiftCard { nav.open(.checkIn) }
            HStack(spacing: 12) {
                StatTile(value: "\(active)", label: l("Active orders", "طلبات نشطة"), icon: "timer")
                StatTile(value: "\(counts["in_progress"] ?? 0)", label: l("In progress", "قيد التنفيذ"), icon: "checkmark.circle")
                StatTile(value: "\(counts["ready"] ?? 0)", label: l("To pay", "للدفع"), icon: "car", accent: CarColors.orange)
            }
            SectionTitle(text: l("Active orders", "الطلبات النشطة"), action: l("Scan plate", "مسح اللوحة")) {
                nav.open(.scan)
            }
            if loading && orders.isEmpty {
                GlassCard { CarLinearProgress() }
            } else if orders.isEmpty {
                EmptyHint(text: l("No active orders yet. Scan a plate to start.", "لا توجد طلبات نشطة بعد. امسح لوحة للبدء."), icon: "car")
            } else {
                ForEach(orders.prefix(5)) { o in
                    OrderSummaryCard(order: o) {
                        nav.openOrder(o.id, screen: o.status == "ready" ? .checkout : .inProgress)
                    }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        if case .success(let list) = await repo.call({ try await $0.orders(scope: "active") }) {
            orders = list.items
            counts = list.counts
        }
        loading = false
    }
}

/// Worker's shift card: light glass, matches Android `ShiftCard` with orbiting face badge and shift timeline.
struct ShiftCard: View {
    let onCheckIn: () -> Void

    var body: some View {
        GlassCard(padding: 0, onClick: onCheckIn) {
            LinearGradient(colors: [CarColors.teal, CarColors.tealGlow, CarColors.amber], startPoint: .leading, endPoint: .trailing)
                .frame(height: 3)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            LiveDot(color: CarColors.amber)
                            Text(l("Not checked in yet", "لم تسجّل الحضور بعد"))
                                .carStyle(.labelMedium, color: Color(hex: 0xB7791F))
                        }
                        Text(l("Morning shift", "الوردية الصباحية")).carStyle(.headlineSmall, color: CarColors.navy)
                        StatusPill(text: l("Shuwaikh · inside · 40 m", "الشويخ · داخل النطاق · ٤٠ م"), color: CarColors.teal)
                    }
                    Spacer()
                    ZStack {
                        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                            let angle = (timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.2) / 3.2) * 360
                            ZStack {
                                Circle().stroke(CarColors.navy.opacity(0.07), lineWidth: 1)
                                Circle()
                                    .trim(from: 0, to: 0.3)
                                    .stroke(CarColors.teal.opacity(0.9), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                    .rotationEffect(.degrees(angle))
                            }
                        }
                        Circle()
                            .fill(RadialGradient(colors: [CarColors.tealLight, .white], center: .center, startRadius: 2, endRadius: 26))
                            .frame(width: 50, height: 50)
                            .overlay(Image(systemName: "faceid").font(.system(size: 22)).foregroundStyle(CarColors.navy))
                    }
                    .frame(width: 70, height: 70)
                }
                Spacer().frame(height: 16)
                ShiftTimeline()
                Spacer().frame(height: 16)
                CarButton(l("Check in with my face", "سجّل الحضور بوجهك"), icon: "faceid", action: onCheckIn)
            }
            .padding(18)
        }
    }
}

private struct ShiftTimeline: View {
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("09:00").carStyle(.labelMedium, color: CarColors.textSecondary)
                Spacer()
                Text(l("Starts in 8 min", "تبدأ بعد ٨ دقائق")).carStyle(.labelMedium, color: CarColors.teal)
                Spacer()
                Text("17:00").carStyle(.labelMedium, color: CarColors.textSecondary)
            }
            Canvas { ctx, size in
                let y = size.height / 2
                var track = Path(); track.move(to: CGPoint(x: 3, y: y)); track.addLine(to: CGPoint(x: size.width - 3, y: y))
                ctx.stroke(track, with: .color(CarColors.navy.opacity(0.07)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                for h in 1..<8 {
                    let x = size.width * CGFloat(h) / 8.0
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 1.6, y: y - 1.6, width: 3.2, height: 3.2)), with: .color(CarColors.navy.opacity(0.18)))
                }
                let nx = size.width * 0.02 + 4
                let r: CGFloat = pulse ? 10 : 6
                ctx.fill(Path(ellipseIn: CGRect(x: nx - r, y: y - r, width: r * 2, height: r * 2)), with: .color(CarColors.amber.opacity(pulse ? 0 : 0.5)))
                ctx.fill(Path(ellipseIn: CGRect(x: nx - 6, y: y - 6, width: 12, height: 12)), with: .color(.white))
                ctx.fill(Path(ellipseIn: CGRect(x: nx - 4, y: y - 4, width: 8, height: 8)), with: .color(CarColors.amber))
            }
            .frame(height: 14)
        }
        .onAppear { withAnimation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) { pulse = true } }
    }
}

/* ==================================================================================== more tab */

struct MoreScreen: View {
    let nav: StationNav
    let userName: String
    let stationName: String
    let access: Access
    let onSignOut: () -> Void

    var body: some View {
        CarPage(title: l("More", "المزيد"), subtitle: stationName.isEmpty ? nil : stationName) {
            GlassCard(onClick: { nav.open(.w7) }) {
                HStack(spacing: 14) {
                    Avatar(name: userName.isEmpty ? "Me" : userName, size: 54)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(userName).carStyle(.titleMedium, color: CarColors.navyInk)
                        Text(l("View my profile", "عرض ملفي")).carStyle(.bodyMedium, color: CarColors.teal)
                    }
                    Spacer()
                    RingProgress(progress: 0.62, size: 46, stroke: 4) {
                        Text("62%").font(.system(size: 11, weight: .bold)).foregroundStyle(CarColors.navy)
                    }
                }
            }

            ForEach(ScreenGroup.allCases, id: \.self) { group in
                let screens = StationScreen.allCases.filter { $0.group == group && $0.inMenu && access.can($0) }
                if !screens.isEmpty {
                    SectionTitle(text: l(group.en, group.ar))
                    GlassCard(padding: 8) {
                        ForEach(screens) { s in
                            CarRow(s.title, subtitle: s.code, icon: s.icon) { nav.open(s) }
                        }
                    }
                }
            }

            // Language toggle right inside More for quick EN/AR switching while signed in
            GlassCard(padding: 12) {
                HStack {
                    Glyph(icon: "globe", size: 38)
                    Spacer().frame(width: 12)
                    Text(l("Language", "اللغة")).carStyle(.titleMedium, color: CarColors.navyInk)
                    Spacer()
                    SegmentedTabs(options: ["EN", "عربي"], selected: isArabic ? 1 : 0) { i in
                        LanguageState.shared.language = i == 1 ? .arabic : .english
                    }
                    .frame(width: 130)
                }
            }

            GlassCard(padding: 6) {
                CarRow(l("Sign out", "تسجيل الخروج"), icon: "rectangle.portrait.and.arrow.right", onClick: onSignOut) { EmptyView() }
            }
            .overlay(RoundedRectangle(cornerRadius: CarShapes.glassCard, style: .continuous).stroke(CarColors.orange.opacity(0.3), lineWidth: 1))

            Text("GarageOS · v0.1.0")
                .carStyle(.labelMedium, color: CarColors.outline)
                .frame(maxWidth: .infinity)
                .padding(8)
        }
    }
}
