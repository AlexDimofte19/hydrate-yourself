import SwiftUI

@main
struct HydrateMayaWatchApp: App {
    @StateObject private var store = HydrationStore.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        WatchSyncManager.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchContentView(store: store)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        store.refreshForTodayIfNeeded()
                    }
                }
        }
    }
}
