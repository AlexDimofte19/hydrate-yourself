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
            ZStack {
                MainHydrationView(store: store, notifications: notifications)

                if store.isShowingSplash {
                    SplashScreenView {
                        withAnimation(.easeInOut(duration: 0.45)) {
                            store.isShowingSplash = false
                        }
                        Task {
                            await notifications.refreshAuthorizationStatus()
                            if notifications.authorizationStatus == .notDetermined {
                                _ = await notifications.requestPermissionAndSchedule()
                            } else if notifications.authorizationStatus == .authorized {
                                await notifications.rescheduleHourlyReminders()
                            }
                        }
                    }
                    .transition(.opacity)
                    .zIndex(20)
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
