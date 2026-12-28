import SwiftUI

struct GameCanvasView: View {
    @EnvironmentObject private var engine: GameEngine

    private let worldW = ScatterLevels.worldWidth
    private let worldH = ScatterLevels.worldHeight

    private var needsAnimation: Bool {
        engine.state.running || engine.level.hasMotion || engine.flashFrames > 0
    }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !needsAnimation)) { timeline in
                Canvas { context, size in
                    drawChamber(context: context, size: size, now: timeline.date.timeIntervalSinceReferenceDate)
                }
                .onChange(of: timeline.date) { _, newDate in
                    engine.advance(to: newDate.timeIntervalSinceReferenceDate)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard geo.size.width > 0, geo.size.height > 0 else { return }
                        let wx = (Double(value.location.x) / Double(geo.size.width)) * worldW
                        let wy = (Double(value.location.y) / Double(geo.size.height)) * worldH
                        engine.setAngleFromCanvasPoint(worldX: wx, worldY: wy)
                    }
            )
        }
        .aspectRatio(worldW / worldH, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.cyan.opacity(0.28), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 4)
    }

    private func drawChamber(context: GraphicsContext, size: CGSize, now: TimeInterval) {
        let sx = Double(size.width) / worldW
        let sy = Double(size.height) / worldH
        let scale = min(sx, sy)

        // Read frameCounter so SwiftUI tracks updates cleanly
        _ = engine.frameCounter

        // 1. Dark radiography lab background
        let bgRect = CGRect(origin: .zero, size: size)
        context.fill(Path(bgRect), with: .color(Color(red: 0.031, green: 0.078, blue: 0.110)))

        // 2. Subtle scientific grid
        var gridPath = Path()
        var gx: Double = 40
        while gx < worldW {
            let x = gx * sx
            gridPath.move(to: CGPoint(x: x, y: 0))
            gridPath.addLine(to: CGPoint(x: x, y: size.height))
            gx += 40
        }
        var gy: Double = 40
        while gy < worldH {
            let y = gy * sy
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: size.width, y: y))
            gy += 40
        }
        context.stroke(gridPath, with: .color(Color(red: 0.47, green: 0.71, blue: 0.78).opacity(0.08)), lineWidth: 1)

        let level = engine.level
        let state = engine.state

        // 3. Motion guide tracks for moving shutters/filters & moving detector
        for obs in level.obstacles {
            if let y0 = obs.y0, let amp = obs.amp {
                let trackX = (obs.x + obs.w * 0.5) * sx
                let topY = max(0, (y0 - amp)) * sy
                let botY = min(worldH, (y0 + amp + obs.h)) * sy
                var track = Path()
                track.move(to: CGPoint(x: trackX, y: topY))
                track.addLine(to: CGPoint(x: trackX, y: botY))
                context.stroke(
                    track,
                    with: .color(obs.kind.color.opacity(0.18)),
                    style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])
                )
            }
        }
        if let dy0 = level.detector.y0, let damp = level.detector.amp {
            let trackX = level.detector.x * sx
            let topY = max(0, (dy0 - damp)) * sy
            let botY = min(worldH, (dy0 + damp)) * sy
            var track = Path()
            track.move(to: CGPoint(x: trackX, y: topY))
            track.addLine(to: CGPoint(x: trackX, y: botY))
            context.stroke(
                track,
                with: .color(Color(red: 0.345, green: 0.941, blue: 0.627).opacity(0.18)),
                style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])
            )
        }

        // 4. Obstacles
        for obs in level.obstacles {
            let rect = CGRect(x: obs.x * sx, y: obs.y * sy, width: obs.w * sx, height: obs.h * sy)
            let cr = min(3.0, min(Double(rect.width), Double(rect.height)) * 0.25)
            let path = Path(roundedRect: rect, cornerRadius: cr)
            context.fill(path, with: .color(obs.kind.color))

            // Subtle highlight edge for visual depth
            let edgeOpacity: Double = (obs.kind == .def || obs.kind == .sc) ? 0.55 : 0.22
            context.stroke(path, with: .color(Color.white.opacity(edgeOpacity)), lineWidth: 0.8)
        }

        // 5. Detector
        let det = level.detector
        let detX = det.x * sx
        let detY = det.y * sy
        let detCenter = CGPoint(x: detX, y: detY)
        let detR = det.radius * scale
        let progress = min(1.0, Double(state.hits) / Double(max(1, level.need)))
        let detRect = CGRect(x: detX - detR, y: detY - detR, width: detR * 2.0, height: detR * 2.0)
        let detCircle = Path(ellipseIn: detRect)

        // Outer soft glow
        let glowR = detR * 1.45
        let glowRect = CGRect(x: detX - glowR, y: detY - glowR, width: glowR * 2.0, height: glowR * 2.0)
        context.fill(
            Path(ellipseIn: glowRect),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 0.275, green: 0.902, blue: 0.588).opacity(0.28 + 0.32 * progress),
                    Color.clear
                ]),
                center: detCenter,
                startRadius: detR * 0.3,
                endRadius: glowR
            )
        )

        context.fill(
            detCircle,
            with: .color(Color(red: 0.275, green: 0.902, blue: 0.588).opacity(0.14 + 0.48 * progress))
        )
        let ringColor = progress >= 1.0
            ? Color(red: 0.345, green: 0.941, blue: 0.627)
            : Color(red: 0.180, green: 0.612, blue: 0.424)
        context.stroke(detCircle, with: .color(ringColor), lineWidth: 2.2)

        // Hits / Need label inside detector
        let countText = Text("\(state.hits)/\(level.need)")
            .font(.system(size: max(9, 11.5 * scale), weight: .bold, design: .rounded))
            .foregroundColor(Color(red: 0.75, green: 0.96, blue: 0.78))
        context.draw(countText, at: detCenter, anchor: .center)

        // DETECTOR caption
        let labelY = min(Double(size.height) - 8.0, detY + detR + 10.0 * scale)
        let detLabel = Text("DETECTOR")
            .font(.system(size: max(7, 9 * scale), weight: .semibold, design: .rounded))
            .foregroundColor(Color(red: 0.345, green: 0.941, blue: 0.627).opacity(0.9))
        context.draw(detLabel, at: CGPoint(x: detX, y: labelY), anchor: .center)

        // 6. Aim guide line when idle
        let angleRad = engine.angleDeg * Double.pi / 180.0
        if !state.running && !engine.isLevelCleared {
            let x1 = (level.tubeX + cos(angleRad) * 38.0) * sx
            let y1 = (level.tubeY + sin(angleRad) * 38.0) * sy
            let x2 = (level.tubeX + cos(angleRad) * 260.0) * sx
            let y2 = (level.tubeY + sin(angleRad) * 260.0) * sy
            var aimPath = Path()
            aimPath.move(to: CGPoint(x: x1, y: y1))
            aimPath.addLine(to: CGPoint(x: x2, y: y2))
            context.stroke(
                aimPath,
                with: .color(Color(red: 0.310, green: 0.827, blue: 0.918).opacity(0.6)),
                style: StrokeStyle(lineWidth: 1.5, dash: [5, 7])
            )
        }

        // 7. X-ray tube housing
        let tubeCenter = CGPoint(x: level.tubeX * sx, y: level.tubeY * sy)
        var tubeCtx = context
        tubeCtx.translateBy(x: tubeCenter.x, y: tubeCenter.y)
        tubeCtx.rotate(by: Angle(radians: angleRad))
        let bodyRect = CGRect(x: -22 * scale, y: -14 * scale, width: 50 * scale, height: 28 * scale)
        tubeCtx.fill(
            Path(roundedRect: bodyRect, cornerRadius: 4 * scale),
            with: .color(Color(red: 0.541, green: 0.627, blue: 0.678))
        )
        let tipRect = CGRect(x: 28 * scale, y: -6 * scale, width: 10 * scale, height: 12 * scale)
        tubeCtx.fill(
            Path(roundedRect: tipRect, cornerRadius: 2 * scale),
            with: .color(Color(red: 0.310, green: 0.827, blue: 0.918))
        )

        // Exposure indicator LED above tube
        let ledX = level.tubeX * sx
        let ledY = (level.tubeY - 32.0) * sy
        let ledR = 5.5 * scale
        let ledRect = CGRect(x: ledX - ledR, y: ledY - ledR, width: ledR * 2.0, height: ledR * 2.0)
        let ledBlink = Int(now / 0.15) % 2 == 0
        let ledColor: Color
        if state.running {
            ledColor = ledBlink
                ? Color(red: 1.0, green: 0.231, blue: 0.188)
                : Color(red: 0.478, green: 0.082, blue: 0.063)
        } else {
            ledColor = Color(red: 0.227, green: 0.290, blue: 0.329)
        }
        context.fill(Path(ellipseIn: ledRect), with: .color(ledColor))

        // 8. Photons with glowing trails
        for p in state.photons {
            guard p.alive && p.delay == 0 else { continue }
            let color: Color
            if p.scattered {
                color = Color(red: 1.0, green: 0.549, blue: 0.259) // #ff8c42
            } else if p.secondary {
                color = Color(red: 0.490, green: 1.0, blue: 0.690) // #7dffb0
            } else {
                let clampedE = min(1.0, max(0.0, (p.energy - 20.0) / 100.0))
                let hueDeg = 190.0 - 130.0 * clampedE
                color = Color(hue: hueDeg / 360.0, saturation: 0.92, brightness: 0.95)
            }

            let curX = p.x * sx
            let curY = p.y * sy
            let curPt = CGPoint(x: curX, y: curY)
            let prevPt = CGPoint(x: p.prevX * sx, y: p.prevY * sy)

            var trail = Path()
            trail.move(to: prevPt)
            trail.addLine(to: curPt)
            context.stroke(trail, with: .color(color.opacity(0.65)), lineWidth: max(1.6, 2.2 * scale))

            let dotR = max(1.6, 2.1 * scale)
            let dotRect = CGRect(x: curX - dotR, y: curY - dotR, width: dotR * 2.0, height: dotR * 2.0)
            context.fill(Path(ellipseIn: dotRect), with: .color(color))
        }

        // 9. Detector completion ripple
        if engine.flashFrames > 0 {
            let expand = Double(40 - engine.flashFrames) * 2.5 * scale
            let rippleR = detR + expand
            let rippleRect = CGRect(
                x: detX - rippleR,
                y: detY - rippleR,
                width: rippleR * 2.0,
                height: rippleR * 2.0
            )
            let alpha = Double(engine.flashFrames) / 40.0
            context.stroke(
                Path(ellipseIn: rippleRect),
                with: .color(Color(red: 0.345, green: 0.941, blue: 0.627).opacity(alpha)),
                lineWidth: 3.0
            )
        }
    }
}
