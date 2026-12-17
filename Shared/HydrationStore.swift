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
    @Published private(set) var dailyHistory: [String: HydrationDayRecord] = [:]
    @Published var activeToast: FeedbackToast?
    @Published var isShowingSplash: Bool = true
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
    private var midnightResetTask: Task<Void, Never>?
    private var dayChangeObserver: NSObjectProtocol?

    private enum Keys {
        static let todayRecord = "hydrate_maya_today_record_v1"
        static let dailyHistory = "hydrate_maya_daily_history_v1"
        static let remindersEnabled = "hydrate_maya_reminders_enabled_v1"
        static let reminderStartHour = "hydrate_maya_start_hour_v1"
        static let reminderEndHour = "hydrate_maya_end_hour_v1"
        static let streakDays = "hydrate_maya_streak_days_v1"
        static let lastGoalMetDate = "hydrate_maya_last_goal_date_v1"
    }

    private init() {
        let todayKey = HydrationDayRecord.todayKey()

        var loadedHistory: [String: HydrationDayRecord] = [:]
        if let historyData = defaults.data(forKey: Keys.dailyHistory),
           let decoded = try? JSONDecoder().decode([String: HydrationDayRecord].self, from: historyData) {
            loadedHistory = decoded
        }

        let initialToday: HydrationDayRecord
        if let data = defaults.data(forKey: Keys.todayRecord),
           let saved = try? JSONDecoder().decode(HydrationDayRecord.self, from: data) {
            // Preserve previous day's record in history if the day rolled over while closed
            loadedHistory[saved.dateKey] = saved
            if saved.dateKey == todayKey {
                initialToday = saved
            } else {
                initialToday = HydrationDayRecord(dateKey: todayKey, entries: [], updatedAt: Date())
            }
        } else if let savedToday = loadedHistory[todayKey] {
            initialToday = savedToday
        } else {
            initialToday = HydrationDayRecord(dateKey: todayKey, entries: [], updatedAt: Date())
        }

        loadedHistory[todayKey] = initialToday
        self.todayRecord = initialToday
        self.dailyHistory = loadedHistory
        if let encodedHistory = try? JSONEncoder().encode(loadedHistory) {
            defaults.set(encodedHistory, forKey: Keys.dailyHistory)
        }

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

        // Automatically refresh the counter the moment local time crosses 12:00 AM midnight
        dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshForTodayIfNeeded()
                self?.scheduleNextMidnightReset()
            }
        }
        scheduleNextMidnightReset()
    }

    /// Ensures the bottle cleanly resets for a new day once local time passes 12:00 AM midnight.
    func refreshForTodayIfNeeded() {
        let currentKey = HydrationDayRecord.todayKey()
        if todayRecord.dateKey != currentKey {
            todayRecord = HydrationDayRecord(dateKey: currentKey, entries: [], updatedAt: Date())
            persist(syncToPeer: true)
        }
    }

    private func scheduleNextMidnightReset() {
        midnightResetTask?.cancel()
        let now = Date()
        guard let nextMidnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 1),
            matchingPolicy: .nextTime
        ) else {
            return
        }
        let delaySeconds = max(1, nextMidnight.timeIntervalSince(now))
        midnightResetTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delaySeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                self?.refreshForTodayIfNeeded()
                self?.scheduleNextMidnightReset()
            }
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

    func syncCurrentStateToPeer() {
        refreshForTodayIfNeeded()
        if let encoded = try? JSONEncoder().encode(todayRecord) {
            WatchSyncManager.shared.pushRecordData(encoded)
        }
    }

    // MARK: - Watch Sync Receiver

    func applyRemoteRecord(_ remote: HydrationDayRecord) {
        refreshForTodayIfNeeded()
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

    // MARK: - Weekly Analytics & Export

    var weeklyAnalytics: WeeklyAnalyticsSummary {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let todayKey = HydrationDayRecord.todayKey(for: today)

        let weekdayFormatter = DateFormatter()
        weekdayFormatter.calendar = calendar
        weekdayFormatter.timeZone = .current
        weekdayFormatter.dateFormat = "EEE"

        var points: [DailyAnalyticsPoint] = []
        for offset in stride(from: -6, through: 0, by: 1) {
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let key = HydrationDayRecord.todayKey(for: date)
            let record = (key == todayKey) ? todayRecord : dailyHistory[key]
            let entries = record?.entries ?? []
            let totalMl = record?.totalMl ?? 0
            let waterMl = record?.waterMl ?? 0
            let fruitMl = record?.fruitMl ?? 0
            let teaMl = record?.teaMl ?? 0
            let fruitCount = entries.filter { $0.category == .fruit }.count
            let teaCount = entries.filter { $0.category == .tea }.count
            let excuseCount = entries.filter { $0.category == .excuse }.count

            points.append(DailyAnalyticsPoint(
                id: key,
                date: date,
                weekdayShort: weekdayFormatter.string(from: date),
                isToday: key == todayKey,
                totalMl: totalMl,
                waterMl: waterMl,
                fruitMl: fruitMl,
                teaMl: teaMl,
                fruitCount: fruitCount,
                teaCount: teaCount,
                excuseCount: excuseCount,
                entries: entries
            ))
        }
        return WeeklyAnalyticsSummary(days: points)
    }

    func exportWeeklyCSVFile() -> URL? {
        let summary = weeklyAnalytics
        let todayKey = HydrationDayRecord.todayKey()
        let timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .short

        var lines: [String] = [
            "Date,Weekday,Total_ml,Total_L,Goal_2L_Met,Water_ml,Fruit_ml,Tea_ml,Fruits_Count,Tea_Cups,Excuses,Entries"
        ]

        for day in summary.days {
            let entrySummary = day.entries
                .map { "\(timeFormatter.string(from: $0.timestamp)) \($0.title) (+\($0.ml)ml)" }
                .joined(separator: " | ")
                .replacingOccurrences(of: "\"", with: "\"\"")

            let row = [
                day.id,
                day.weekdayShort,
                "\(day.totalMl)",
                String(format: "%.2f", Double(day.totalMl) / 1000.0),
                day.metGoal ? "Yes" : "No",
                "\(day.waterMl)",
                "\(day.fruitMl)",
                "\(day.teaMl)",
                "\(day.fruitCount)",
                "\(day.teaCount)",
                "\(day.excuseCount)",
                "\"\(entrySummary)\""
            ].joined(separator: ",")
            lines.append(row)
        }

        let csvString = lines.joined(separator: "\n")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("HydrateMaya_Weekly_\(todayKey).csv")
        do {
            try csvString.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    func exportWeeklyJSONFile() -> URL? {
        struct ExportPayload: Codable {
            let exportedAt: Date
            let dailyGoalMl: Int
            let days: [HydrationDayRecord]
        }

        let summary = weeklyAnalytics
        let todayKey = HydrationDayRecord.todayKey()
        let records: [HydrationDayRecord] = summary.days.map { day in
            if day.isToday {
                return todayRecord
            }
            return dailyHistory[day.id] ?? HydrationDayRecord(dateKey: day.id, entries: [], updatedAt: day.date)
        }

        let payload = ExportPayload(
            exportedAt: Date(),
            dailyGoalMl: HydrationDayRecord.dailyGoalMl,
            days: records
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("HydrateMaya_Weekly_\(todayKey).json")
        do {
            let data = try encoder.encode(payload)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// Clears saved weekly analytics after Alex downloads them to his Mac.
    func refreshAnalytics(includeToday: Bool) {
        let todayKey = HydrationDayRecord.todayKey()
        if includeToday {
            todayRecord = HydrationDayRecord(dateKey: todayKey, entries: [], updatedAt: Date())
            dailyHistory = [todayKey: todayRecord]
            persist(syncToPeer: true)
        } else {
            dailyHistory = [todayKey: todayRecord]
            persistHistoryOnly()
        }
        showToast(
            message: includeToday ? "weekly analytics & today's bottle refreshed ✨" : "past week analytics cleared for a fresh week ✨",
            deltaText: "refreshed",
            emoji: "📊",
            isExcuse: false,
            isCelebration: false
        )
    }

    private func persistHistoryOnly() {
        if let encodedHistory = try? JSONEncoder().encode(dailyHistory) {
            defaults.set(encodedHistory, forKey: Keys.dailyHistory)
        }
    }

    private func persist(syncToPeer: Bool) {
        dailyHistory[todayRecord.dateKey] = todayRecord
        persistHistoryOnly()

        if let encoded = try? JSONEncoder().encode(todayRecord) {
            defaults.set(encoded, forKey: Keys.todayRecord)
            if syncToPeer {
                WatchSyncManager.shared.pushRecordData(encoded)
            }
        }
    }
}
