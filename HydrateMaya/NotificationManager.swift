import Foundation
import UserNotifications

@MainActor
final class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()

    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let categoryId = "HYDRATE_MAYA_REMINDER"
    private let littleSipActionId = "ACTION_LITTLE_SIP"
    private let drinkGlassActionId = "ACTION_DRINK_GLASS"
    private let excuseActionId = "ACTION_EXCUSE"
    private let snoozeActionId = "ACTION_SNOOZE_15"
    private let hourlyPrefix = "hydrate_maya_hour_"
    private var lastExcuseId: String?

    private override init() {
        super.init()
    }

    func configure() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        let sipAction = UNNotificationAction(
            identifier: littleSipActionId,
            title: "Little sip (25 ml) 💧",
            options: []
        )
        let drinkAction = UNNotificationAction(
            identifier: drinkGlassActionId,
            title: "Drank a glass (200 ml) 🥛",
            options: []
        )
        let excuseAction = UNNotificationAction(
            identifier: excuseActionId,
            title: "Make an excuse 😠",
            options: []
        )
        let snoozeAction = UNNotificationAction(
            identifier: snoozeActionId,
            title: "In 15 mins 🙈",
            options: []
        )

        let category = UNNotificationCategory(
            identifier: categoryId,
            actions: [sipAction, drinkAction, excuseAction, snoozeAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        center.setNotificationCategories([category])

        Task {
            await refreshAuthorizationStatus()
        }
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestPermissionAndSchedule() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            if granted {
                await rescheduleHourlyReminders()
            }
            return granted
        } catch {
            return false
        }
    }

    /// Schedules offline local hourly reminders from startHour (10 AM) through endHour (10 PM).
    /// iOS automatically mirrors these to Maya's paired Apple Watch!
    func rescheduleHourlyReminders() async {
        let center = UNUserNotificationCenter.current()
        let store = HydrationStore.shared

        // Remove previous hourly schedules
        let existing = await center.pendingNotificationRequests()
        let toRemove = existing
            .map(\.identifier)
            .filter { $0.hasPrefix(hourlyPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: toRemove)

        guard store.remindersEnabled else { return }

        let start = max(0, min(23, store.reminderStartHour))
        let end = max(start, min(23, store.reminderEndHour))
        let messages = HydrationMessages.hourlyReminders.shuffled()

        for (offset, hour) in (start...end).enumerated() {
            let content = UNMutableNotificationContent()
            content.title = "Water the Maya 🪴💧"
            content.body = messages[offset % messages.count]
            content.sound = .default
            content.categoryIdentifier = categoryId

            var dateComponents = DateComponents()
            dateComponents.hour = hour
            dateComponents.minute = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            let request = UNNotificationRequest(
                identifier: "\(hourlyPrefix)\(hour)",
                content: content,
                trigger: trigger
            )

            try? await center.add(request)
        }
    }

    /// Fires a real local notification in 5 seconds so you can test the iPhone + Apple Watch buzz immediately.
    func sendTestNotification(delaySeconds: TimeInterval = 5) async {
        let granted = await requestPermissionAndSchedule()
        guard granted else { return }

        let content = UNMutableNotificationContent()
        content.title = "Water the Maya 🪴💧"
        content.body = HydrationMessages.hourlyReminders.randomElement()
            ?? "it is time to water the snacc (that's you, drink some water)"
        content.sound = .default
        content.categoryIdentifier = categoryId

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, delaySeconds), repeats: false)
        let request = UNNotificationRequest(
            identifier: "hydrate_maya_test_\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        try? await UNUserNotificationCenter.current().add(request)
    }

    private func scheduleFollowUp(title: String, body: String, delaySeconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = categoryId

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delaySeconds, repeats: false)
        let request = UNNotificationRequest(
            identifier: "hydrate_maya_followup_\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let actionId = response.actionIdentifier
        await MainActor.run {
            switch actionId {
            case littleSipActionId:
                if let sip = WaterOption.all.first(where: { $0.id == "small_sip" }) {
                    HydrationStore.shared.addWater(sip)
                }
            case drinkGlassActionId:
                if let glass = WaterOption.all.first(where: { $0.id == "glass" }) {
                    HydrationStore.shared.addWater(glass)
                }
            case excuseActionId:
                let pool = ExcuseItem.all.filter { $0.id != lastExcuseId }
                if let excuse = (pool.isEmpty ? ExcuseItem.all : pool).randomElement() {
                    lastExcuseId = excuse.id
                    HydrationStore.shared.logExcuse(excuse)
                    scheduleFollowUp(
                        title: "\"\(excuse.title)\" \(excuse.emoji)",
                        body: excuse.comeback,
                        delaySeconds: 2
                    )
                }
            case snoozeActionId:
                scheduleFollowUp(
                    title: "15 mins are up! ⏰💧",
                    body: "okay no more delaying, it is time to water the snacc 😌💦",
                    delaySeconds: 15 * 60
                )
            default:
                break
            }
        }
    }
}
