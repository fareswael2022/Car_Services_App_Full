import SwiftUI

enum FaceScanState: Hashable { case idle, scanning, verifying, success, failed }
enum FaceCue: Hashable { case look, blink, turnLeft, turnRight, hold }
enum CheckStatus: Hashable { case waiting, working, passed, failed }

/* Normalised landmark polylines for the wireframe face (x, y in 0..1 of the face circle). */
private let faceJaw: [(CGFloat, CGFloat)] = [(0.22,0.38),(0.23,0.50),(0.27,0.62),(0.34,0.73),(0.42,0.80),(0.50,0.82),(0.58,0.80),(0.66,0.73),(0.73,0.62),(0.77,0.50),(0.78,0.38)]
private let faceBrow: [(CGFloat, CGFloat)] = [(0.22,0.38),(0.30,0.24),(0.40,0.18),(0.50,0.16),(0.60,0.18),(0.70,0.24),(0.78,0.38)]
private let faceBrowL: [(CGFloat, CGFloat)] = [(0.29,0.36),(0.36,0.32),(0.44,0.35)]
private let faceBrowR: [(CGFloat, CGFloat)] = [(0.56,0.35),(0.64,0.32),(0.71,0.36)]
private let faceEyeL: [(CGFloat, CGFloat)] = [(0.31,0.43),(0.37,0.40),(0.43,0.43),(0.37,0.46),(0.31,0.43)]
private let faceEyeR: [(CGFloat, CGFloat)] = [(0.57,0.43),(0.63,0.40),(0.69,0.43),(0.63,0.46),(0.57,0.43)]
private let faceNose: [(CGFloat, CGFloat)] = [(0.50,0.40),(0.50,0.52),(0.45,0.58),(0.50,0.60),(0.55,0.58),(0.50,0.52)]
private let faceMouth: [(CGFloat, CGFloat)] = [(0.40,0.68),(0.46,0.66),(0.50,0.67),(0.54,0.66),(0.60,0.68),(0.50,0.72),(0.40,0.68)]
private let faceMesh: [((CGFloat, CGFloat), (CGFloat, CGFloat))] = [
    ((0.37,0.40),(0.50,0.40)), ((0.63,0.40),(0.50,0.40)), ((0.43,0.43),(0.45,0.58)), ((0.57,0.43),(0.55,0.58)),
    ((0.31,0.43),(0.27,0.62)), ((0.69,0.43),(0.73,0.62)), ((0.45,0.58),(0.40,0.68)), ((0.55,0.58),(0.60,0.68)),
    ((0.40,0.68),(0.34,0.73)), ((0.60,0.68),(0.66,0.73)), ((0.50,0.72),(0.50,0.82)), ((0.36,0.32),(0.40,0.18)),
    ((0.64,0.32),(0.60,0.18)), ((0.50,0.40),(0.50,0.16)), ((0.27,0.62),(0.45,0.58)), ((0.73,0.62),(0.55,0.58)),
]
private let faceAllLines = [faceJaw, faceBrow, faceBrowL, faceBrowR, faceEyeL, faceEyeR, faceNose, faceMouth]

/// Professional face-verification viewfinder (96-tick Face-ID enrolment ring, wireframe landmark mesh, scan beam).
struct FaceScanner: View {
    let progress: Double
    let state: FaceScanState
    var light: Bool = false

    private var accent: Color {
        switch state {
        case .success: Color(hex: 0x5FE0B0)
        case .failed: CarColors.orange
        default: CarColors.tealGlow
        }
    }

    private var ringColor: Color {
        guard light else { return accent }
        switch state {
        case .success: return Color(hex: 0x12A37A)
        case .failed: return CarColors.orange
        default: return CarColors.teal
        }
    }

    var body: some View {
        let active = state == .scanning || state == .verifying
        let p = min(max(progress, 0), 1)
        let idleTick = light ? CarColors.navy.opacity(0.10) : Color.white.opacity(0.16)
        let cornerColor = light ? CarColors.navy.opacity(0.22) : Color.white.opacity(0.35)
        let meshAlpha: Double = state == .success ? 0.15 : 1.0

        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !active)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let beam = (sin(t * 2.6) + 1) / 2
                let sweepAngle = (t.truncatingRemainder(dividingBy: 2.6) / 2.6) * 360
                let breathe = 0.35 + 0.65 * ((sin(t * 4.2) + 1) / 2)

                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    let outer = min(size.width, size.height) / 2 * 0.96
                    let face = outer * 0.74

                    // soft halo
                    let haloR = outer * 1.05
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: c.x - haloR, y: c.y - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .radialGradient(Gradient(colors: [ringColor.opacity(light ? 0.10 : 0.16), .clear]), center: c, startRadius: 0, endRadius: haloR)
                    )

                    // 96-tick ring
                    let ticks = 96
                    for i in 0..<ticks {
                        let a = (Double(i) * 360.0 / Double(ticks) - 90.0) * .pi / 180.0
                        let frac = Double(i) / Double(ticks)
                        let lit = frac < p
                        let near = active && !lit && frac < p + 0.04
                        let len = lit ? outer * 0.13 : outer * 0.08
                        let r1 = outer - len
                        let col = lit ? ringColor : (near ? ringColor.opacity(0.55 * breathe) : idleTick)
                        var tick = Path()
                        tick.move(to: CGPoint(x: c.x + cos(a) * r1, y: c.y + sin(a) * r1))
                        tick.addLine(to: CGPoint(x: c.x + cos(a) * outer, y: c.y + sin(a) * outer))
                        ctx.stroke(tick, with: .color(col), style: StrokeStyle(lineWidth: lit ? 3.2 : 2.0, lineCap: .round))
                    }

                    // comet sweeping around the face circle
                    if active {
                        var arc = Path()
                        arc.addArc(center: c, radius: face, startAngle: .degrees(sweepAngle - 90), endAngle: .degrees(sweepAngle - 10), clockwise: false)
                        ctx.stroke(arc, with: .color(ringColor.opacity(0.85)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }

                    // face circle
                    if light {
                        let pad = face + 9
                        let outerRect = CGRect(x: c.x - pad, y: c.y - pad, width: pad * 2, height: pad * 2)
                        ctx.fill(Path(ellipseIn: outerRect), with: .color(.white))
                        ctx.stroke(Path(ellipseIn: outerRect), with: .color(CarColors.navy.opacity(0.08)), lineWidth: 1)
                    }
                    let faceRect = CGRect(x: c.x - face, y: c.y - face, width: face * 2, height: face * 2)
                    ctx.fill(Path(ellipseIn: faceRect), with: .color(Color(hex: 0x0A1C33).opacity(0.85)))
                    ctx.stroke(Path(ellipseIn: faceRect), with: .color(accent.opacity(0.35)), lineWidth: 1)

                    // mesh + beam clipped to face circle
                    var innerCtx = ctx
                    innerCtx.clip(to: Path(ellipseIn: faceRect))
                    innerCtx.fill(Path(ellipseIn: faceRect),
                                  with: .radialGradient(Gradient(colors: [accent.opacity(0.12), .clear]), center: c, startRadius: 0, endRadius: face))
                    let box = face * 2
                    let ox = c.x - face, oy = c.y - face
                    func pt(_ xy: (CGFloat, CGFloat)) -> CGPoint { CGPoint(x: ox + xy.0 * box, y: oy + xy.1 * box) }
                    let lineColor = accent.opacity(0.32 * meshAlpha)
                    for (a, b) in faceMesh {
                        var path = Path(); path.move(to: pt(a)); path.addLine(to: pt(b))
                        innerCtx.stroke(path, with: .color(accent.opacity(0.18 * meshAlpha)), lineWidth: 1)
                    }
                    for poly in faceAllLines {
                        var path = Path()
                        if let first = poly.first { path.move(to: pt(first)) }
                        for v in poly.dropFirst() { path.addLine(to: pt(v)) }
                        innerCtx.stroke(path, with: .color(lineColor), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                    }
                    for (idx, xy) in faceAllLines.flatMap({ $0 }).enumerated() {
                        let twinkle = active ? (0.45 + 0.55 * (breathe + Double(idx) * 0.13).truncatingRemainder(dividingBy: 1)) : 0.8
                        let p0 = pt(xy)
                        innerCtx.fill(Path(ellipseIn: CGRect(x: p0.x - 2.2, y: p0.y - 2.2, width: 4.4, height: 4.4)),
                                      with: .color(accent.opacity(twinkle * meshAlpha)))
                    }
                    if active {
                        let y = oy + box * (0.1 + 0.8 * beam)
                        let band = CGRect(x: ox, y: y - 36, width: box, height: 72)
                        innerCtx.fill(Path(band), with: .linearGradient(Gradient(colors: [.clear, accent.opacity(0.28), .clear]),
                                                                        startPoint: CGPoint(x: ox, y: y - 36), endPoint: CGPoint(x: ox, y: y + 36)))
                        var beamLine = Path(); beamLine.move(to: CGPoint(x: ox, y: y)); beamLine.addLine(to: CGPoint(x: ox + box, y: y))
                        innerCtx.stroke(beamLine, with: .color(accent.opacity(0.85)), lineWidth: 1.4)
                    }

                    // four corner marks
                    let m = outer, k = outer * 0.16
                    for (dx, dy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
                        let corner = CGPoint(x: c.x + dx * m, y: c.y + dy * m)
                        var cp = Path()
                        cp.move(to: CGPoint(x: corner.x - dx * k, y: corner.y))
                        cp.addLine(to: corner)
                        cp.addLine(to: CGPoint(x: corner.x, y: corner.y - dy * k))
                        ctx.stroke(cp, with: .color(cornerColor), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    }
                }
            }

            if state == .success || state == .failed {
                Circle().fill(accent).frame(width: 84, height: 84)
                    .overlay(Image(systemName: state == .failed ? "xmark" : "checkmark").font(.system(size: 36, weight: .bold)).foregroundStyle(CarColors.navy))
                    .transition(.scale.combined(with: .opacity))
            }
            if state == .verifying {
                ProgressView().tint(accent).scaleEffect(1.6).transition(.opacity)
            }

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text("\(Int(p * 100))%")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(ringColor)
                        .padding(.trailing, 6).padding(.bottom, 22)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(.easeInOut(duration: 0.4), value: state)
    }
}

/// Instruction line under the scanner with an animated cue icon (look, blink, turn).
struct FaceCueLine: View {
    let cue: FaceCue
    let text: String
    var light: Bool = false

    @State private var nudge = false

    var body: some View {
        let cueColor = light ? CarColors.teal : CarColors.tealGlow
        let icon: String = switch cue {
        case .blink: "eye"
        case .turnLeft, .turnRight: "arrow.backward"
        default: "viewfinder"
        }
        let dx: CGFloat = switch cue {
        case .turnLeft: nudge ? -6 : 0
        case .turnRight: nudge ? 6 : 0
        default: 0
        }
        HStack(spacing: 12) {
            Circle()
                .stroke(cueColor.opacity(0.4), lineWidth: 1)
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundStyle(cueColor)
                        .rotationEffect(.degrees(cue == .turnRight ? 180 : 0))
                        .scaleEffect(x: 1, y: cue == .blink && nudge ? 0.25 : 1)
                        .offset(x: dx)
                )
            Text(text).font(.system(size: 18, weight: .bold)).foregroundStyle(light ? CarColors.navy : .white)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { nudge = true }
        }
    }
}

/// Small glass status chip used over the dark/light scanner screen.
struct ScanChip: View {
    let text: String
    let dot: Color
    var live: Bool = false
    var light: Bool = false

    var body: some View {
        HStack(spacing: 7) {
            if live { LiveDot(color: dot) } else { Circle().fill(dot).frame(width: 7, height: 7) }
            Text(text)
                .font(.system(size: 11, weight: .semibold)).tracking(0.4)
                .foregroundStyle(light ? CarColors.textTertiary : Color.white.opacity(0.85))
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(Capsule().fill(light ? Color.white.opacity(0.85) : Color.white.opacity(0.06)))
        .overlay(Capsule().stroke(light ? CarColors.navy.opacity(0.07) : Color.white.opacity(0.10), lineWidth: 1))
    }
}

/// One verification line: icon ring, title, detail, and an animated status on the end.
struct VerifyRow: View {
    let title: String
    let detail: String
    let icon: String
    let status: CheckStatus

    var body: some View {
        let tint: Color = switch status {
        case .passed: CarColors.teal
        case .failed: CarColors.orange
        default: CarColors.outline
        }
        HStack(spacing: 12) {
            Glyph(icon: icon, size: 40, active: status == .passed, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(CarColors.navyInk)
                Text(detail).font(.system(size: 12.5)).foregroundStyle(CarColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            switch status {
            case .working:
                ProgressView().tint(CarColors.teal).frame(width: 26, height: 26)
            case .passed:
                Circle().fill(CarColors.teal).frame(width: 26, height: 26)
                    .overlay(Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white))
            case .failed:
                Circle().fill(CarColors.orange).frame(width: 26, height: 26)
                    .overlay(Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white))
            case .waiting:
                Circle().stroke(CarColors.divider, lineWidth: 1.5).frame(width: 26, height: 26)
            }
        }
        .padding(.vertical, 7)
        .animation(.easeInOut(duration: 0.25), value: status)
    }
}

/// Rounded strip of step dots (prompt progress).
struct CueDots: View {
    let count: Int
    let current: Int
    var light: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i <= current ? (light ? CarColors.teal : CarColors.tealGlow) : (light ? CarColors.navy.opacity(0.10) : Color.white.opacity(0.18)))
                    .frame(width: i == current ? 22 : 7, height: 7)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: current)
    }
}
