import SwiftUI

struct LevelSelectView: View {
    @EnvironmentObject private var engine: GameEngine
    @Binding var selectedTab: AppTab

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    progressHeader

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(ScatterLevels.all) { lvl in
                            let record = engine.records[lvl.id]
                            let isCurrent = engine.currentLevelIndex == lvl.id
                            let isLocked = !engine.isLevelSelectable(lvl.id)

                            Button {
                                guard !isLocked else { return }
                                engine.loadLevel(lvl.id, showFact: true)
                                selectedTab = .play
                            } label: {
                                LevelCard(level: lvl, record: record, isCurrent: isCurrent, isLocked: isLocked)
                            }
                            .buttonStyle(.plain)
                            .disabled(isLocked)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .background(Color(red: 0.024, green: 0.055, blue: 0.082).ignoresSafeArea())
            .navigationTitle("All 20 Levels")
        }
    }

    private var progressHeader: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Progress")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(engine.totalClearedCount) / \(ScatterLevels.all.count) Cleared")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
            }
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                Text("\(engine.totalStarsCount) / \(ScatterLevels.all.count * 3)")
                    .font(.headline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.yellow.opacity(0.14), in: Capsule())
        }
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct LevelCard: View {
    let level: LevelDefinition
    let record: LevelRecord?
    let isCurrent: Bool
    let isLocked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("L\(level.number)")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(isCurrent ? Color.cyan : Color.white.opacity(0.10), in: Capsule())
                    .foregroundStyle(isCurrent ? .black : .cyan)

                Spacer()

                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else if level.hasMotion {
                    Image(systemName: "waveform.path")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            Text(level.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isLocked ? .white.opacity(0.45) : .white)
                .lineLimit(1)

            HStack(spacing: 3) {
                let stars = record?.stars ?? 0
                ForEach(1...3, id: \.self) { s in
                    Image(systemName: s <= stars ? "star.fill" : "star")
                        .font(.caption2)
                        .foregroundStyle(s <= stars ? .yellow : .gray.opacity(0.35))
                }
                Spacer()
                if let best = record {
                    Text(String(format: "%.2f mGy", best.bestDose))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                } else {
                    Text(String(format: "Par %.2f", level.par))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.white.opacity(isCurrent ? 0.10 : 0.05),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isCurrent ? Color.cyan.opacity(0.7) : Color.white.opacity(0.08), lineWidth: isCurrent ? 1.5 : 1)
        )
    }
}
