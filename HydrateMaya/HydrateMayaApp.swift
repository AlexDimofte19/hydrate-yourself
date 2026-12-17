import SwiftUI

@main
struct HydrateMayaApp: App {
    @StateObject private var store = HydrationStore.shared
    @StateObject private var notifications = NotificationManager.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        WatchSyncManager.shared.activate()
        NotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if store.hasCompletedNamePrank {
                    MainHydrationView(store: store, notifications: notifications)
                } else {
                    NamePrankView(store: store)
                }
            }
            .preferredColorScheme(.light)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    store.refreshForTodayIfNeeded()
                    Task {
                        await notifications.refreshAuthorizationStatus()
                        if notifications.authorizationStatus == .authorized {
                            await notifications.rescheduleHourlyReminders()
                        }
                    }
                }
            }
        }
    }
}
