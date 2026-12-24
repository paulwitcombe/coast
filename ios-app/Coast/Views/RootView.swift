import SwiftUI

struct RootView: View {
    @Environment(CoastStore.self) private var store
    @State private var screen: AppScreen = LaunchConfig.screen

    var body: some View {
        TabView(selection: $screen) {
            PlanningView()
                .tabItem { Label(AppScreen.week.title, systemImage: AppScreen.week.icon) }
                .tag(AppScreen.week)
            LiveBeachView()
                .tabItem { Label(AppScreen.beach.title, systemImage: AppScreen.beach.icon) }
                .tag(AppScreen.beach)
            SpotsView()
                .tabItem { Label(AppScreen.spots.title, systemImage: AppScreen.spots.icon) }
                .tag(AppScreen.spots)
            SettingsView()
                .tabItem { Label(AppScreen.settings.title, systemImage: AppScreen.settings.icon) }
                .tag(AppScreen.settings)
        }
        .tint(CoastTheme.sea)
        .background(CoastTheme.background.ignoresSafeArea())
    }
}
