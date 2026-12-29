import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var engine: GameEngine
    var onReturnToMenu: () -> Void = {}
    @State private var showResetConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Gameplay") {
                    Toggle("Haptic feedback", isOn: $engine.hapticsEnabled)
                    Toggle("Show physics fact before levels", isOn: $engine.factsEnabled)
                    Button("Main Menu", action: onReturnToMenu)
                }

                Section("Progress") {
                    LabeledContent("Levels cleared", value: "\(engine.totalClearedCount) / \(ScatterLevels.all.count)")
                    LabeledContent("Stars earned", value: "\(engine.totalStarsCount) / \(ScatterLevels.all.count * 3)")

                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("Reset level progress", systemImage: "trash")
                    }
                }

                Section("About") {
                    LabeledContent("App", value: "Scatter Matter")
                    LabeledContent("Version", value: "1.0.0")
                    LabeledContent("Edition", value: "Full Game (All 20 Levels)")
                    LabeledContent("Creator", value: "ArtemisInk")
                    if let privacyURL = URL(string: "https://artemisink.vip/scattermatter/privacy/") {
                        Link("Privacy Policy", destination: privacyURL)
                    }
                }
            }
            .navigationTitle("Settings")
            .alert("Reset level progress?", isPresented: $showResetConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    engine.resetAllProgress()
                }
            } message: {
                Text("This clears all earned stars and best simulated dose records on this device.")
            }
        }
    }
}
