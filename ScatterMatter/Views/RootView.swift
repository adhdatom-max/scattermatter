import SwiftUI

enum AppTab: Hashable {
    case play
    case levels
    case learn
    case settings
}

struct RootView: View {
    @EnvironmentObject private var engine: GameEngine
    @State private var selectedTab: AppTab = .play
    @State private var showStartMenu = true

    var body: some View {
        if showStartMenu {
            StartScreenView(
                onPlay: {
                    engine.markStarted()
                    selectedTab = .play
                    showStartMenu = false
                },
                onContinue: {
                    engine.resumePlay()
                    engine.markStarted()
                    selectedTab = .play
                    showStartMenu = false
                },
                onOpenLevels: {
                    engine.markStarted()
                    selectedTab = .levels
                    showStartMenu = false
                },
                onStartAgain: {
                    engine.resetAllProgress()
                    engine.markStarted()
                    selectedTab = .play
                    showStartMenu = false
                }
            )
        } else {
            TabView(selection: $selectedTab) {
                GameView(selectedTab: $selectedTab, onReturnToMenu: { showStartMenu = true })
                    .tabItem {
                        Label("Play", systemImage: "scope")
                    }
                    .tag(AppTab.play)

                LevelSelectView(selectedTab: $selectedTab)
                    .tabItem {
                        Label("Levels", systemImage: "square.grid.2x2.fill")
                    }
                    .tag(AppTab.levels)

                LessonsView()
                    .tabItem {
                        Label("Learn", systemImage: "book.fill")
                    }
                    .tag(AppTab.learn)

                SettingsView(onReturnToMenu: { showStartMenu = true })
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                    .tag(AppTab.settings)
            }
            .tint(Color(red: 0.310, green: 0.827, blue: 0.918))
        }
    }
}

private struct StartScreenView: View {
    @EnvironmentObject private var engine: GameEngine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onPlay: () -> Void
    let onContinue: () -> Void
    let onOpenLevels: () -> Void
    let onStartAgain: () -> Void

    @State private var confirmStartAgain = false

    var body: some View {
        ZStack {
            Color(red: 0.024, green: 0.055, blue: 0.082).ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()

                StartBeamMark(animated: !reduceMotion)
                    .frame(width: 168, height: 112)
                    .accessibilityHidden(true)

                VStack(spacing: 8) {
                    Text("Scatter Matter")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Aim the beam. Keep the dose low.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                    if engine.hasSavedProgress {
                        Text("\(engine.totalStarsCount) / \(ScatterLevels.all.count * 3) stars")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.yellow.opacity(0.9))
                    }
                }

                VStack(spacing: 12) {
                    if engine.hasSavedProgress {
                        Button(action: onContinue) {
                            VStack(spacing: 4) {
                                Text("Continue")
                                    .font(.headline.weight(.bold))
                                Text(engine.continueLevelName)
                                    .font(.caption.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.16, green: 0.72, blue: 0.86))

                        Button(action: onOpenLevels) {
                            Text("Level List")
                                .font(.headline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)

                        Button(role: .destructive) {
                            confirmStartAgain = true
                        } label: {
                            Text("Start Again")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.bordered)
                        .tint(.orange)
                    } else {
                        Button(action: onPlay) {
                            Text("Play")
                                .font(.headline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.16, green: 0.72, blue: 0.86))
                    }
                }
                .padding(18)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Spacer()
            }
            .padding(.horizontal, 22)
        }
        .alert("Start again?", isPresented: $confirmStartAgain) {
            Button("Cancel", role: .cancel) {}
            Button("Start Again", role: .destructive, action: onStartAgain)
        } message: {
            Text("This clears saved stars and dose records, then starts at Level 1.")
        }
    }
}

private struct StartBeamMark: View {
    let animated: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !animated)) { timeline in
            Canvas { context, size in
                let t = animated ? timeline.date.timeIntervalSinceReferenceDate : 0
                let pulse = animated ? (0.55 + 0.45 * (0.5 + 0.5 * sin(t * 2.2))) : 0.85
                let midY = size.height * 0.52
                let prism = CGPoint(x: size.width * 0.46, y: midY)

                var beam = Path()
                beam.move(to: CGPoint(x: 8, y: midY + 10))
                beam.addLine(to: prism)
                context.stroke(beam, with: .color(Color.cyan.opacity(0.9)), lineWidth: 3)

                var prismPath = Path()
                prismPath.move(to: CGPoint(x: prism.x, y: prism.y - 34))
                prismPath.addLine(to: CGPoint(x: prism.x + 30, y: prism.y + 22))
                prismPath.addLine(to: CGPoint(x: prism.x - 30, y: prism.y + 22))
                prismPath.closeSubpath()
                context.stroke(prismPath, with: .color(Color.cyan.opacity(0.85)), lineWidth: 2)

                let rays: [(CGFloat, Color)] = [
                    (-18, Color(red: 0.55, green: 0.95, blue: 1.0)),
                    (0, Color(red: 0.49, green: 1.0, blue: 0.72)),
                    (16, Color(red: 1.0, green: 0.78, blue: 0.42))
                ]
                for ray in rays {
                    var path = Path()
                    path.move(to: prism)
                    path.addLine(to: CGPoint(x: size.width - 8, y: midY + ray.0))
                    context.stroke(path, with: .color(ray.1.opacity(pulse)), lineWidth: 2.5)
                }
            }
        }
    }
}
