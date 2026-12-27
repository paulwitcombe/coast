import BackgroundTasks
import SwiftUI

@main
struct CoastApp: App {
    @State private var store = CoastStore()

    init() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "uk.coast.app.refresh", using: nil) { task in
            task.setTaskCompleted(success: true)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .task { await store.refresh() }
        }
    }
}
