import Foundation
import SwiftUI

struct FeedbackToast: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let deltaText: String?
    let emoji: String
    let isExcuse: Bool
    let isCelebration: Bool
}

@MainActor
final class HydrationStore: ObservableObject {
    static let shared = HydrationStore()

    @Published var todayRecord: HydrationDayRecord
    @Published var activeToast: FeedbackToast?
    @Published var hasCompletedNamePrank: Bool {
        didSet { defaults.set(hasCompletedNamePrank, forKey: Keys.hasCompletedPrank) }
    }
    @Published var remindersEnabled: Bool {
        didSet { defaults.set(remindersEnabled, forKey: Keys.remindersEnabled) }
    }
    @Published var reminderStartHour: Int {
        didSet { defaults.set(reminderStartHour, forKey: Keys.reminderStartHour) }
    }
    @Published var reminderEndHour: Int {
        didSet { defaults.set(reminderEndHour, forKey: Keys.reminderEndHour) }
    }
    @Published var streakDays: Int {
        didSet { defaults.set(streakDays, forKey: Keys.streakDays) }
    }

    private let defaults = UserDefaults.standard
    private var toastDismissTask: Task<Void, Never>?

    private enum Keys {
        static let todayRecord = "hydrate_maya_today_record_v1"
        static let hasCompletedPrank = "hydrate_maya_prank_done_v1"
        static let remindersEnabled = "hydrate_maya_reminders_enabled_v1"
        static let reminderStartHour = "hydrate_maya_start_hour_v1"
        static let reminderEndHour = "hydrate_maya_end_hour_v1"
        static let streakDays = "hydrate_maya_streak_days_v1"
        static let lastGoalMetDate = "hydrate_maya_last_goal_date_v1"
    }

    private init() {
        let todayKey = HydrationDayRecord.todayKey()
        if let data = defaults.data(forKey: Keys.todayRecord),
           let saved = try? JSONDecoder().decode(HydrationDayRecord.self, from: data),
           saved.dateKey == todayKey {
            self.todayRecord = saved
        } else {
            self.todayRecord = HydrationDayRecord(dateKey: todayKey, entries: [], updatedAt: Date())
        }

        self.hasCompletedNamePrank = defaults.bool(forKey: Keys.hasCompletedPrank)

        if defaults.object(forKey: Keys.remindersEnabled) == nil {
            self.remindersEnabled = true
        } else {
            self.remindersEnabled = defaults.bool(forKey: Keys.remindersEnabled)
        }

        let savedStart = defaults.object(forKey: Keys.reminderStartHour) as? Int
        let savedEnd = defaults.object(forKey: Keys.reminderEndHour) as? Int
        self.reminderStartHour = savedStart ?? 10 // 10:00 AM default
        self.reminderEndHour = savedEnd ?? 22     // 10:00 PM default
        self.streakDays = defaults.integer(forKey: Keys.streakDays)
    }

    /// Ensures the bottle cleanly resets for a new day if the calendar date rolled over.
    func refreshForTodayIfNeeded() {
        let currentKey = HydrationDayRecord.todayKey()
        if todayRecord.dateKey != currentKey {
            todayRecord = HydrationDayRecord(dateKey: currentKey, entries: [], updatedAt: Date())
            persist(syncToPeer: true)
        }
    }

    // MARK: - Logging Actions

    func addWater(_ option: WaterOption) {
        refreshForTodayIfNeeded()
        let wasGoalReached = todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        let entry = HydrationEntry(
            itemId: option.id,
            title: option.name,
            emoji: option.emoji,
            ml: option.ml,
            category: .water
        )
        todayRecord.entries.insert(entry, at: 0)
        todayRecord.updatedAt = Date()
        persist(syncToPeer: true)

        let justReachedGoal = !wasGoalReached && todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        updateStreakIfGoalReached(justReachedGoal)

        let praise = HydrationMessages.randomPraise(for: .water, reachedGoal: justReachedGoal)
        showToast(
            message: praise,
            deltaText: "+\(option.ml) ml",
            emoji: justReachedGoal ? "🎉" : option.emoji,
            isExcuse: false,
            isCelebration: justReachedGoal
        )
    }

    func removeLastWater(of option: WaterOption? = nil) {
        refreshForTodayIfNeeded()
        let index: Int?
        if let option {
            index = todayRecord.entries.firstIndex(where: { $0.itemId == option.id && $0.category == .water })
        } else {
            index = todayRecord.entries.firstIndex(where: { $0.category == .water })
        }
        guard let idx = index else { return }
        let removed = todayRecord.entries.remove(at: idx)
        todayRecord.updatedAt = Date()
        persist(syncToPeer: true)
        showToast(
            message: "took back \(removed.title.lowercased()) (no cheating tho 👀)",
            deltaText: "-\(removed.ml) ml",
            emoji: "↩️",
            isExcuse: false,
            isCelebration: false
        )
    }

    func addFruit(_ fruit: FruitItem) {
        refreshForTodayIfNeeded()
        let wasGoalReached = todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        let entry = HydrationEntry(
            itemId: fruit.id,
            title: fruit.name,
            emoji: fruit.emoji,
            ml: fruit.ml,
            category: .fruit
        )
        todayRecord.entries.insert(entry, at: 0)
        todayRecord.updatedAt = Date()
        persist(syncToPeer: true)

        let justReachedGoal = !wasGoalReached && todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        updateStreakIfGoalReached(justReachedGoal)

        let praise = HydrationMessages.randomPraise(for: .fruit, reachedGoal: justReachedGoal)
        showToast(
            message: praise,
            deltaText: "+\(fruit.ml) ml",
            emoji: justReachedGoal ? "🎉" : fruit.emoji,
            isExcuse: false,
            isCelebration: justReachedGoal
        )
    }

    func addTea(_ tea: TeaItem) {
        refreshForTodayIfNeeded()
        let wasGoalReached = todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        let entry = HydrationEntry(
            itemId: tea.id,
            title: tea.name,
            emoji: tea.emoji,
            ml: tea.ml,
            category: .tea
        )
        todayRecord.entries.insert(entry, at: 0)
        todayRecord.updatedAt = Date()
        persist(syncToPeer: true)

        let justReachedGoal = !wasGoalReached && todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        updateStreakIfGoalReached(justReachedGoal)

        let praise = HydrationMessages.randomPraise(for: .tea, reachedGoal: justReachedGoal)
        showToast(
            message: praise,
            deltaText: "+\(tea.ml) ml",
            emoji: justReachedGoal ? "🎉" : tea.emoji,
            isExcuse: false,
            isCelebration: justReachedGoal
        )
    }

    func removeTea(_ tea: TeaItem) {
        refreshForTodayIfNeeded()
        guard let idx = todayRecord.entries.firstIndex(where: { $0.itemId == tea.id && $0.category == .tea }) else {
            return
        }
        let removed = todayRecord.entries.remove(at: idx)
        todayRecord.updatedAt = Date()
        persist(syncToPeer: true)
        showToast(
            message: "removed 1 cup of \(tea.name.lowercased()) 🫖",
            deltaText: "-\(removed.ml) ml",
            emoji: "➖",
            isExcuse: false,
            isCelebration: false
        )
    }

    func logExcuse(_ excuse: ExcuseItem) {
        refreshForTodayIfNeeded()
        let wasGoalReached = todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        if excuse.mercyMl > 0 {
            let entry = HydrationEntry(
                itemId: excuse.id,
                title: "\(excuse.title) (mercy)",
                emoji: excuse.emoji,
                ml: excuse.mercyMl,
                category: .excuse
            )
            todayRecord.entries.insert(entry, at: 0)
            todayRecord.updatedAt = Date()
            persist(syncToPeer: true)
        }
        let justReachedGoal = !wasGoalReached && todayRecord.totalMl >= HydrationDayRecord.dailyGoalMl
        updateStreakIfGoalReached(justReachedGoal)

        showToast(
            message: excuse.comeback,
            deltaText: excuse.mercyMl > 0 ? "+\(excuse.mercyMl) ml mercy" : "0 ml 😭",
            emoji: excuse.emoji,
            isExcuse: true,
            isCelebration: false
        )
    }

    func deleteEntry(_ entry: HydrationEntry) {
        todayRecord.entries.removeAll { $0.id == entry.id }
        todayRecord.updatedAt = Date()
        persist(syncToPeer: true)
    }

    func resetToday() {
        todayRecord = HydrationDayRecord(
            dateKey: HydrationDayRecord.todayKey(),
            entries: [],
            updatedAt: Date()
        )
        persist(syncToPeer: true)
        showToast(
            message: "fresh bottle ready for watering the Maya 🪴💧",
            deltaText: "0 ml",
            emoji: "🫧",
            isExcuse: false,
            isCelebration: false
        )
    }

    func teaCount(for tea: TeaItem) -> Int {
        todayRecord.count(forItemId: tea.id)
    }

    // MARK: - Watch Sync Receiver

    func applyRemoteRecord(_ remote: HydrationDayRecord) {
        let currentKey = HydrationDayRecord.todayKey()
        guard remote.dateKey == currentKey else { return }
        if remote.updatedAt >= todayRecord.updatedAt {
            todayRecord = remote
            persist(syncToPeer: false)
        }
    }

    // MARK: - Helpers

    private func updateStreakIfGoalReached(_ justReached: Bool) {
        guard justReached else { return }
        let todayKey = HydrationDayRecord.todayKey()
        let lastDate = defaults.string(forKey: Keys.lastGoalMetDate)
        if lastDate != todayKey {
            streakDays += 1
            defaults.set(todayKey, forKey: Keys.lastGoalMetDate)
        }
    }

    private func showToast(
        message: String,
        deltaText: String?,
        emoji: String,
        isExcuse: Bool,
        isCelebration: Bool
    ) {
        toastDismissTask?.cancel()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
            activeToast = FeedbackToast(
                message: message,
                deltaText: deltaText,
                emoji: emoji,
                isExcuse: isExcuse,
                isCelebration: isCelebration
            )
        }
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: isCelebration ? 5_500_000_000 : 4_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.3)) {
                    self?.activeToast = nil
                }
            }
        }
    }

    func dismissToast() {
        toastDismissTask?.cancel()
        withAnimation(.easeOut(duration: 0.25)) {
            activeToast = nil
        }
    }

    private func persist(syncToPeer: Bool) {
        if let encoded = try? JSONEncoder().encode(todayRecord) {
            defaults.set(encoded, forKey: Keys.todayRecord)
            if syncToPeer {
                WatchSyncManager.shared.pushRecordData(encoded)
            }
        }
    }
}
