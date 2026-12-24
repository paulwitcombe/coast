import SwiftUI

@main
struct CoastApp: App {
    @State private var store = CoastStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .task { await store.refresh() }
        }
    }
}
