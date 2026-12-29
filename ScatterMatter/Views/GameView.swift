import SwiftUI

struct GameView: View {
    @EnvironmentObject private var engine: GameEngine
    @Binding var selectedTab: AppTab
    var onReturnToMenu: () -> Void = {}
    @State private var showLegend = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    headerCard
                    statsRow
                    GameCanvasView()
                    feedbackBanner
                    if engine.lastResult?.pass != true {
                        controlsCard
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 96)
            }
            .background(Color(red: 0.024, green: 0.055, blue: 0.082).ignoresSafeArea())
            .navigationTitle("Scatter Matter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        onReturnToMenu()
                    } label: {
                        Label("Menu", systemImage: "house")
                            .font(.subheadline.weight(.medium))
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showLegend = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("Material guide")

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            engine.showHint.toggle()
                        }
                    } label: {
                        Image(systemName: engine.showHint ? "lightbulb.fill" : "lightbulb")
                            .foregroundStyle(engine.showHint ? .yellow : .accentColor)
                    }
                    .accessibilityLabel("Toggle hint")
                }
            }
            .sheet(isPresented: $showLegend) {
                MaterialLegendSheet()
            }
            .background(Color(red: 0.024, green: 0.055, blue: 0.082).ignoresSafeArea())
        }
    }

    private var headerCard: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("LEVEL \(engine.level.number) OF \(ScatterLevels.all.count)")
                    .font(.caption2.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(Color.cyan)
                Text(engine.level.name)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
            }

            Spacer()

            // Stars for this level
            let earned = engine.records[engine.currentLevelIndex]?.stars ?? 0
            HStack(spacing: 3) {
                ForEach(1...3, id: \.self) { star in
                    Image(systemName: star <= earned ? "star.fill" : "star")
                        .font(.subheadline)
                        .foregroundStyle(star <= earned ? .yellow : .gray.opacity(0.45))
                }
            }

            // Quick prev / next level steppers
            HStack(spacing: 4) {
                Button {
                    if engine.currentLevelIndex > 0 {
                        engine.loadLevel(engine.currentLevelIndex - 1, showFact: true)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.bold))
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .disabled(!engine.canRoamLevels || engine.currentLevelIndex == 0 || engine.state.running)

                Button {
                    if engine.currentLevelIndex + 1 < ScatterLevels.all.count {
                        engine.loadLevel(engine.currentLevelIndex + 1, showFact: true)
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .disabled(!engine.canRoamLevels || engine.currentLevelIndex + 1 >= ScatterLevels.all.count || engine.state.running)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var statsRow: some View {
        let scatterPct = Int((engine.state.scatterFraction * 100.0).rounded())
        let scatterWarning = scatterPct > 10

        return HStack(spacing: 8) {
            StatChip(
                label: "Captured",
                value: "\(engine.state.hits)/\(engine.level.need)",
                accent: engine.state.hits >= engine.level.need ? .green : .cyan
            )
            StatChip(
                label: "Scatter",
                value: "\(scatterPct)%",
                accent: scatterWarning ? .orange : .secondary
            )
            StatChip(
                label: "Dose",
                value: String(format: "%.2f", engine.state.dose),
                accent: engine.state.dose <= engine.level.par ? .green : .yellow
            )
            StatChip(
                label: "Par",
                value: String(format: "%.2f", engine.level.par),
                accent: .secondary
            )
        }
    }

    @ViewBuilder
    private var feedbackBanner: some View {
        if let result = engine.lastResult {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: result.pass ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(result.pass ? .green : .orange)
                    Text(result.pass ? "Image accepted!" : "Image not accepted")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    if result.pass {
                        HStack(spacing: 2) {
                            ForEach(1...3, id: \.self) { s in
                                Image(systemName: s <= result.stars ? "star.fill" : "star")
                                    .font(.caption)
                                    .foregroundStyle(s <= result.stars ? .yellow : .gray.opacity(0.4))
                            }
                        }
                    }
                    Spacer()
                }

                let pct = Int((result.scatter * 100.0).rounded())
                if result.pass {
                    Text("Captured \(result.hits)/\(engine.level.need) · \(pct)% scatter · \(String(format: "%.2f", result.dose)) simulated mGy")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                } else {
                    let reason = result.hits < engine.level.need
                        ? "Not enough photons reached the detector."
                        : "Too much scatter reached the detector (over 10%)."
                    Text("\(reason) This exposure captured \(result.hits)/\(engine.level.need). Dose carries over.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }

                if result.pass {
                    HStack(spacing: 8) {
                        if result.stars < 3 {
                            Button {
                                engine.prepareRetry()
                            } label: {
                                Label("Try Again", systemImage: "arrow.counterclockwise")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .tint(.yellow)
                        }

                        if engine.allLevelsComplete {
                            Button {
                                selectedTab = .levels
                            } label: {
                                Label("All 20 Complete", systemImage: "trophy.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.yellow)
                        } else if engine.currentLevelIndex + 1 < ScatterLevels.all.count {
                            Button {
                                engine.loadLevel(engine.currentLevelIndex + 1, showFact: true)
                            } label: {
                                Label("Next Level", systemImage: "arrow.right")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                        }
                    }
                }
            }
            .padding(10)
            .background(
                (result.pass ? Color.green : Color.orange).opacity(0.14),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke((result.pass ? Color.green : Color.orange).opacity(0.4), lineWidth: 1)
            )
        } else if engine.showHint {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                    .padding(.top, 2)
                Text(engine.level.hint)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                Spacer(minLength: 0)
            }
            .padding(11)
            .background(Color.yellow.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
            )
        } else if engine.showFactBanner && !engine.currentFact.isEmpty {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "atom")
                    .foregroundStyle(.cyan)
                    .padding(.top, 2)
                Text(engine.currentFact)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.85))
                Spacer(minLength: 0)
                Button {
                    engine.showFactBanner = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(10)
            .background(Color.cyan.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            Text("Drag on the chamber or use the sliders to aim, then press Expose.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
        }
    }

    private var controlsCard: some View {
        VStack(spacing: 12) {
            SliderRow(
                title: "Beam Angle",
                valueText: "\(Int(engine.angleDeg))°",
                value: $engine.angleDeg,
                range: -80...80,
                step: 1,
                tint: .cyan,
                disabled: engine.state.running
            )

            SliderRow(
                title: "Tube Voltage",
                valueText: "\(Int(engine.kvp)) kVp",
                value: $engine.kvp,
                range: 50...125,
                step: 1,
                tint: Color(red: 0.49, green: 0.85, blue: 1.0),
                disabled: engine.state.running
            )

            SliderRow(
                title: "Exposure",
                valueText: "\(Int(engine.mas)) mAs",
                value: $engine.mas,
                range: 1...20,
                step: 1,
                tint: Color(red: 1.0, green: 0.72, blue: 0.30),
                disabled: engine.state.running
            )

            HStack(spacing: 10) {
                Button {
                    engine.resetLevel()
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold))
                        .frame(height: 46)
                        .padding(.horizontal, 14)
                }
                .buttonStyle(.bordered)
                .tint(.gray)

                Button {
                    engine.fireExposure()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: engine.state.running ? "rays" : "bolt.fill")
                        Text(engine.state.running ? "Exposing…" : "Expose")
                            .font(.headline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 46)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.16, green: 0.72, blue: 0.86))
                .disabled(engine.state.running)
            }
            .padding(.top, 2)
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct StatChip: View {
    let label: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(accent == .secondary ? .white : accent)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct SliderRow: View {
    let title: String
    let valueText: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let tint: Color
    let disabled: Bool

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(valueText)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(tint)
                    .monospacedDigit()
            }
            Slider(value: $value, in: range, step: step)
                .tint(tint)
                .disabled(disabled)
        }
    }
}

private struct MaterialLegendSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Chamber Materials") {
                    ForEach(ObstacleKind.allCases, id: \.self) { kind in
                        HStack(spacing: 12) {
                            Text(kind.badgeText)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.black)
                                .frame(width: 32, height: 32)
                                .background(kind.color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.displayName)
                                    .font(.subheadline.weight(.semibold))
                                Text(kind.shortDescription)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                Section("Scoring Rules") {
                    Label("Capture at least the target photon count on the green detector.", systemImage: "checkmark.circle")
                        .font(.caption)
                    Label("Keep Compton scatter (orange photons) at 10% or below.", systemImage: "exclamationmark.circle")
                        .font(.caption)
                    Label("Earn 3 stars by keeping simulated dose at or below level Par.", systemImage: "star.fill")
                        .font(.caption)
                }
            }
            .navigationTitle("Chamber Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
