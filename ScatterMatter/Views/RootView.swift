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

    var body: some View {
        TabView(selection: $selectedTab) {
            GameView(selectedTab: $selectedTab)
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

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(AppTab.settings)
        }
        .tint(Color(red: 0.310, green: 0.827, blue: 0.918))
    }
}
