import SwiftUI

/* ========================================================================== floating navigation */

struct NavItem: Identifiable, Hashable {
    let id = UUID()
    let label: String
    let icon: String
}

private let navBarHeight: CGFloat = 68

/// Floating navigation: translucent capsule with evenly spaced tabs and the centre plate-scanner orb.
/// `onCenter == nil` hides the centre scan orb (when the user cannot start orders).
struct FloatingNavBar: View {
    let items: [NavItem]
    let selected: Int
    let onSelect: (Int) -> Void
    var onCenter: (() -> Void)? = nil
    let centerLabel: String

    var body: some View {
        let half = items.count / 2
        HStack(spacing: 0) {
            ForEach(0..<half, id: \.self) { i in
                NavTab(item: items[i], active: i == selected) { onSelect(i) }
                    .frame(maxWidth: .infinity)
            }
            if let onCenter {
                ScanTab(label: centerLabel, onClick: onCenter)
                    .frame(maxWidth: .infinity)
            }
            ForEach(half..<items.count, id: \.self) { i in
                NavTab(item: items[i], active: i == selected) { onSelect(i) }
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 6)
        .frame(height: navBarHeight)
        .background(Capsule().fill(Color(hex: 0xFDFEFF)))
        .overlay(Capsule().stroke(CarColors.navy.opacity(0.06), lineWidth: 1))
        .shadow(color: CarColors.navy.opacity(0.18), radius: 16, x: 0, y: 8)
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
    }
}

private struct NavTab: View {
    let item: NavItem
    let active: Bool
    let onClick: () -> Void

    var body: some View {
        let tint = active ? CarColors.teal : CarColors.textSecondary.opacity(0.7)
        VStack(spacing: 3) {
            ZStack {
                Capsule()
                    .fill(CarColors.teal.opacity(0.12))
                    .frame(width: 50, height: 30)
                    .scaleEffect(x: active ? 1 : 0.5, y: 1)
                    .opacity(active ? 1 : 0)
                Image(systemName: item.icon)
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(tint)
            }
            .frame(width: 50, height: 30)
            Text(item.label)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .frame(width: 62, height: navBarHeight)
        .animation(.spring(response: 0.28, dampingFraction: 0.65), value: active)
        .softClick(onClick)
        .accessibilityLabel(item.label)
    }
}

/// Centre scanner tab: line-art licence plate inside a gradient hairline ring with a laser sweep on tap.
private struct ScanTab: View {
    let label: String
    let onClick: () -> Void

    @State private var pressed = false
    @State private var sweep: CGFloat = 0

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    let r = min(size.width, size.height) / 2
                    // soft glow + gradient hairline ring
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                        with: .radialGradient(Gradient(colors: [CarColors.teal.opacity(0.14), .clear]), center: c, startRadius: 0, endRadius: r)
                    )
                    let ringRect = CGRect(x: c.x - (r - 0.8), y: c.y - (r - 0.8), width: (r - 0.8) * 2, height: (r - 0.8) * 2)
                    ctx.stroke(
                        Path(ellipseIn: ringRect),
                        with: .conicGradient(Gradient(colors: [CarColors.teal, CarColors.tealGlow, CarColors.amber, CarColors.teal]), center: c),
                        lineWidth: 1.4
                    )

                    // plate in thin lines
                    let pw = r * 1.18
                    let ph = r * 0.66
                    let pl = c.x - pw / 2
                    let pt = c.y - ph / 2
                    let stroke: CGFloat = 1.4
                    ctx.stroke(Path(roundedRect: CGRect(x: pl, y: pt, width: pw, height: ph), cornerRadius: 2.5),
                               with: .color(CarColors.navy), lineWidth: stroke)
                    let bandY = pt + ph * 0.32
                    var band = Path(); band.move(to: CGPoint(x: pl + stroke, y: bandY)); band.addLine(to: CGPoint(x: pl + pw - stroke, y: bandY))
                    ctx.stroke(band, with: .color(CarColors.teal), lineWidth: stroke)
                    var div = Path(); div.move(to: CGPoint(x: c.x, y: bandY + 2)); div.addLine(to: CGPoint(x: c.x, y: pt + ph - 2))
                    ctx.stroke(div, with: .color(CarColors.navy), lineWidth: stroke * 0.85)
                    let midY = bandY + (pt + ph - bandY) / 2
                    for side in [-1.0, 1.0] {
                        let cx = c.x + side * pw * 0.25
                        var dash = Path(); dash.move(to: CGPoint(x: cx - pw * 0.11, y: midY)); dash.addLine(to: CGPoint(x: cx + pw * 0.11, y: midY))
                        ctx.stroke(dash, with: .color(CarColors.navy), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                    }

                    // laser sweep while tapped
                    if sweep > 0 {
                        let y = pt - 3 + (ph + 6) * sweep
                        var laser = Path(); laser.move(to: CGPoint(x: pl - 3, y: y)); laser.addLine(to: CGPoint(x: pl + pw + 3, y: y))
                        ctx.stroke(laser, with: .color(CarColors.teal), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    }
                }
                .frame(width: 36, height: 36)
                .scaleEffect(pressed ? 0.9 : 1)
                .animation(.spring(response: 0.25, dampingFraction: 0.45), value: pressed)
            }
            .frame(width: 50, height: 30)
            Text(label).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(CarColors.navy).lineLimit(1)
        }
        .frame(width: 66, height: navBarHeight)
        .contentShape(Rectangle())
        .onTapGesture {
            pressed = true
            withAnimation(.easeInOut(duration: 0.25)) { sweep = 1 }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 220_000_000)
                pressed = false
                sweep = 0
                onClick()
            }
        }
        .accessibilityLabel(label)
    }
}

/* ================================================================================== charts */

/// Rounded bars that grow in; the highlighted bar is navy, others soft teal.
struct BarChart: View {
    let values: [Double]
    let labels: [String]
    var highlight: Int? = nil

    @State private var grow: CGFloat = 0

    var body: some View {
        let hi = highlight ?? (values.count - 1)
        let maxVal = max(values.max() ?? 1, 1)
        VStack(spacing: 4) {
            GeometryReader { geo in
                let count = max(values.count, 1)
                let slot = geo.size.width / CGFloat(count)
                let barW = slot * 0.46
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                        let h = max(4, geo.size.height * CGFloat(v / maxVal) * grow)
                        RoundedRectangle(cornerRadius: barW / 2, style: .continuous)
                            .fill(i == hi ? CarColors.navy : CarColors.teal.opacity(0.28))
                            .frame(width: barW, height: h)
                            .frame(width: slot, height: geo.size.height, alignment: .bottom)
                    }
                }
            }
            .frame(height: 128)
            HStack(spacing: 0) {
                ForEach(Array(labels.enumerated()), id: \.offset) { _, label in
                    Text(label).font(.system(size: 11)).foregroundStyle(CarColors.textSecondary)
                        .frame(maxWidth: .infinity).multilineTextAlignment(.center)
                }
            }
        }
        .frame(height: 150)
        .onAppear { withAnimation(.easeOut(duration: 0.8)) { grow = 1 } }
        .onChange(of: values) { _, _ in
            grow = 0
            withAnimation(.easeOut(duration: 0.8)) { grow = 1 }
        }
    }
}

/// Smooth line with a soft area fill.
struct Sparkline: View {
    let values: [Double]
    var color: Color = CarColors.teal

    @State private var reveal: CGFloat = 0

    var body: some View {
        Canvas { ctx, size in
            guard values.count >= 2 else { return }
            let maxVal = values.max() ?? 1
            let minVal = values.min() ?? 0
            let span = max(maxVal - minVal, 1)
            let pts: [CGPoint] = values.enumerated().map { i, v in
                CGPoint(
                    x: size.width * CGFloat(i) / CGFloat(values.count - 1),
                    y: size.height - CGFloat((v - minVal) / span) * size.height * 0.85 - size.height * 0.05
                )
            }
            var line = Path()
            line.move(to: pts[0])
            for i in 1..<pts.count {
                let c = (pts[i - 1].x + pts[i].x) / 2
                line.addCurve(to: pts[i], control1: CGPoint(x: c, y: pts[i - 1].y), control2: CGPoint(x: c, y: pts[i].y))
            }
            var area = line
            area.addLine(to: CGPoint(x: size.width, y: size.height))
            area.addLine(to: CGPoint(x: 0, y: size.height))
            area.closeSubpath()

            ctx.clip(to: Path(CGRect(x: 0, y: 0, width: size.width * reveal, height: size.height)))
            ctx.fill(area, with: .linearGradient(Gradient(colors: [color.opacity(0.22), .clear]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            ctx.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
        .frame(maxWidth: .infinity).frame(height: 70)
        .onAppear { withAnimation(.easeOut(duration: 1.0)) { reveal = 1 } }
        .onChange(of: values) { _, _ in
            reveal = 0
            withAnimation(.easeOut(duration: 1.0)) { reveal = 1 }
        }
    }
}

/// Progress ring with a centre slot (shift progress, plan usage).
struct RingProgress<Content: View>: View {
    let progress: Double
    var size: CGFloat = 92
    var stroke: CGFloat = 8
    var color: Color = CarColors.teal
    var track: Color = CarColors.navy.opacity(0.07)
    @ViewBuilder var content: () -> Content

    @State private var animated: Double = 0

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: stroke)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(animated, 0), 1)))
                .stroke(color, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
            content()
        }
        .frame(width: size, height: size)
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { animated = progress } }
        .onChange(of: progress) { _, p in withAnimation(.easeOut(duration: 0.9)) { animated = p } }
    }
}

extension RingProgress where Content == EmptyView {
    init(progress: Double, size: CGFloat = 92, stroke: CGFloat = 8, color: Color = CarColors.teal, track: Color = CarColors.navy.opacity(0.07)) {
        self.init(progress: progress, size: size, stroke: stroke, color: color, track: track, content: { EmptyView() })
    }
}

/// Horizontal meter (seat usage, scans quota).
struct MeterBar: View {
    let progress: Double
    var color: Color = CarColors.teal
    @State private var animated: Double = 0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(CarColors.navy.opacity(0.07))
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.7), color], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * CGFloat(min(max(animated, 0), 1)))
            }
        }
        .frame(height: 8)
        .onAppear { withAnimation(.easeOut(duration: 0.8)) { animated = progress } }
        .onChange(of: progress) { _, p in withAnimation(.easeOut(duration: 0.8)) { animated = p } }
    }
}

/* =============================================================================== camera mock */

/// Dark camera viewfinder: corner brackets, a sweeping scan line and an overlay slot.
struct CameraViewfinder<Overlay: View>: View {
    var oval: Bool = false
    var accent: Color = CarColors.tealGlow
    @ViewBuilder var overlay: () -> Overlay

    @State private var scanDown = false

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x1C3350), Color(hex: 0x060F1C)], center: .center, startRadius: 10, endRadius: 240)
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                Canvas { ctx, size in
                    if oval {
                        let ow = size.width * 0.55
                        let oh = ow * 1.3
                        let rect = CGRect(x: (size.width - ow) / 2, y: (size.height - oh) / 2, width: ow, height: oh)
                        ctx.fill(Path(ellipseIn: rect), with: .color(accent.opacity(0.12)))
                        ctx.stroke(Path(ellipseIn: rect), with: .color(accent.opacity(0.9)), lineWidth: 2)
                    } else {
                        let bw = size.width * 0.72
                        let bh = bw * 0.36
                        let l = (size.width - bw) / 2
                        let t = (size.height - bh) / 2
                        let c: CGFloat = 26
                        let corners: [(CGPoint, CGFloat, CGFloat)] = [
                            (CGPoint(x: l, y: t), 1, 1),
                            (CGPoint(x: l + bw, y: t), -1, 1),
                            (CGPoint(x: l, y: t + bh), 1, -1),
                            (CGPoint(x: l + bw, y: t + bh), -1, -1),
                        ]
                        for (o, dx, dy) in corners {
                            var p = Path()
                            p.move(to: CGPoint(x: o.x + c * dx, y: o.y))
                            p.addLine(to: o)
                            p.addLine(to: CGPoint(x: o.x, y: o.y + c * dy))
                            ctx.stroke(p, with: .color(accent), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        }
                    }
                }
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, accent.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom))
                    .frame(height: 60)
                    .offset(y: h * (scanDown ? 0.85 : 0.15) - 30)
                    .frame(width: w, height: h, alignment: .top)
            }
            overlay()
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .onAppear {
            withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: true)) { scanDown = true }
        }
    }
}

extension CameraViewfinder where Overlay == EmptyView {
    init(oval: Bool = false, accent: Color = CarColors.tealGlow) {
        self.init(oval: oval, accent: accent, overlay: { EmptyView() })
    }
}

/// Little "live" dot that pulses (recording, online, timer running).
struct LiveDot: View {
    var color: Color = CarColors.teal
    @State private var pulse = false

    var body: some View {
        Circle()
            .fill(color.opacity(pulse ? 1 : 0.3))
            .frame(width: 8, height: 8)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
            }
    }
}

struct BigNumber: View {
    let text: String
    var color: Color = CarColors.navy
    var size: CGFloat = 34

    var body: some View {
        Text(text).font(.system(size: size, weight: .heavy)).tracking(-0.8).foregroundStyle(color)
    }
}
