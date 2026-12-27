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
                .tabItem { Label(store.siteKind.liveTab, systemImage: AppScreen.beach.icon) }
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
        .grayscale(store.monochrome ? 1 : 0)
        .sheet(item: Binding(
            get: { store.explainer },
            set: { store.explainer = $0 }
        )) { term in
            TermExplainerSheet(term: term)
        }
    }
}

struct TermExplainerSheet: View {
    var term: TermExplainer
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(term.title)
                    .font(.coastMono(.title3, weight: .bold))
                    .foregroundStyle(CoastTheme.foreground)
                Text(term.body)
                    .font(.coastMono(.body))
                    .foregroundStyle(CoastTheme.muted)
                Spacer()
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CoastTheme.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium])
    }
}

struct ExplainerButton: View {
    @Environment(CoastStore.self) private var store
    var term: TermExplainer

    var body: some View {
        Button {
            store.explainer = term
        } label: {
            Text("i")
                .font(.coastMono(.caption2, weight: .bold))
                .foregroundStyle(CoastTheme.muted)
                .frame(width: 16, height: 16)
                .overlay(Circle().stroke(CoastTheme.muted, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Explain \(term.title)")
    }
}
