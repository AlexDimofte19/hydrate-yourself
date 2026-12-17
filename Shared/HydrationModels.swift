import Foundation

enum HydrationCategory: String, Codable, CaseIterable, Identifiable {
    case water
    case fruit
    case tea
    case excuse

    var id: String { rawValue }
}

struct WaterOption: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let emoji: String
    let ml: Int

    static let all: [WaterOption] = [
        WaterOption(id: "small_sip", name: "Little Sip", subtitle: "baby steps", emoji: "💧", ml: 25),
        WaterOption(id: "half_glass", name: "Half a Glass", subtitle: "halfway hero", emoji: "🫧", ml: 100),
        WaterOption(id: "glass", name: "Glass of Water", subtitle: "classic hydration", emoji: "🥛", ml: 200),
        WaterOption(id: "bottle", name: "Full Bottle", subtitle: "absolute legend", emoji: "🧴", ml: 500)
    ]
}

struct FruitItem: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String
    let ml: Int
    let waterPercent: String
    let cuteTagline: String

    /// Strictly the 5 requested fruits with realistic average water content per piece.
    static let all: [FruitItem] = [
        FruitItem(id: "apple", name: "Apple", emoji: "🍎", ml: 156, waterPercent: "86% water", cuteTagline: "crunchy hydration"),
        FruitItem(id: "banana", name: "Banana", emoji: "🍌", ml: 89, waterPercent: "75% water", cuteTagline: "sweet little boost"),
        FruitItem(id: "dragonfruit", name: "Dragonfruit", emoji: "🐉", ml: 168, waterPercent: "84% water", cuteTagline: "fancy pink water"),
        FruitItem(id: "mango", name: "Mango", emoji: "🥭", ml: 172, waterPercent: "83% water", cuteTagline: "juicy sunshine"),
        FruitItem(id: "kiwi", name: "Kiwi", emoji: "🥝", ml: 63, waterPercent: "83% water", cuteTagline: "tiny green legend")
    ]
}

struct TeaItem: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String
    let ml: Int
    let note: String

    static let all: [TeaItem] = [
        TeaItem(id: "peppermint", name: "Peppermint Tea", emoji: "🌿", ml: 200, note: "maya approved delicacy"),
        TeaItem(id: "matcha", name: "Matcha", emoji: "🍵", ml: 200, note: "definitely not just grass"),
        TeaItem(id: "chamomile", name: "Chamomile", emoji: "🌼", ml: 200, note: "cozy caffeine-free"),
        TeaItem(id: "fruit_tea", name: "Berry / Fruit Tea", emoji: "🫖", ml: 200, note: "flavored leaf water"),
        TeaItem(id: "green_black", name: "Green / Black Tea", emoji: "☕️", ml: 200, note: "mildly counts 👀")
    ]
}

struct ExcuseItem: Identifiable, Hashable {
    let id: String
    let title: String
    let emoji: String
    let mercyMl: Int
    let comeback: String

    static let all: [ExcuseItem] = [
        ExcuseItem(
            id: "soup",
            title: "But I had soup",
            emoji: "🍲",
            mercyMl: 100,
            comeback: "soup is wet food, not a beverage Maya 😭 (+100 ml soup mercy points, now go drink real water)"
        ),
        ExcuseItem(
            id: "tea_morning",
            title: "I had tea this morning",
            emoji: "🍵",
            mercyMl: 0,
            comeback: "that was hours ago!! you cannot survive all day on one morning leaf-bath 🪴💧"
        ),
        ExcuseItem(
            id: "no_taste",
            title: "Water tastes weird",
            emoji: "😤",
            mercyMl: 0,
            comeback: "put a lemon, ice, or a cute straw in it — the snacc still needs watering 🍋✨"
        ),
        ExcuseItem(
            id: "not_thirsty",
            title: "I'm not even thirsty",
            emoji: "🙄",
            mercyMl: 0,
            comeback: "your plants never text you when they're thirsty either, yet here we are 🌿💧"
        )
    ]
}

struct HydrationEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let itemId: String
    let title: String
    let emoji: String
    let ml: Int
    let category: HydrationCategory
    let timestamp: Date

    init(
        id: UUID = UUID(),
        itemId: String,
        title: String,
        emoji: String,
        ml: Int,
        category: HydrationCategory,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.itemId = itemId
        self.title = title
        self.emoji = emoji
        self.ml = ml
        self.category = category
        self.timestamp = timestamp
    }
}

struct HydrationDayRecord: Codable, Equatable {
    let dateKey: String
    var entries: [HydrationEntry]
    var updatedAt: Date

    static let dailyGoalMl: Int = 2000

    var totalMl: Int {
        max(0, entries.reduce(0) { $0 + $1.ml })
    }

    var progress: Double {
        min(1.0, Double(totalMl) / Double(Self.dailyGoalMl))
    }

    var percentComplete: Int {
        Int((Double(totalMl) / Double(Self.dailyGoalMl) * 100.0).rounded())
    }

    var litersFormatted: String {
        String(format: "%.2f L", Double(totalMl) / 1000.0)
    }

    func count(forItemId itemId: String) -> Int {
        entries.filter { $0.itemId == itemId }.count
    }

    var glassCount: Int {
        entries.filter { $0.category == .water }.count
    }

    var totalTeaCups: Int {
        entries.filter { $0.category == .tea }.count
    }

    var waterMl: Int {
        entries.filter { $0.category == .water }.reduce(0) { $0 + $1.ml }
    }

    var fruitMl: Int {
        entries.filter { $0.category == .fruit }.reduce(0) { $0 + $1.ml }
    }

    var teaMl: Int {
        entries.filter { $0.category == .tea }.reduce(0) { $0 + $1.ml }
    }

    var excuseCount: Int {
        entries.filter { $0.category == .excuse }.count
    }

    var metGoal: Bool {
        totalMl >= Self.dailyGoalMl
    }

    static func todayKey(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct DailyAnalyticsPoint: Identifiable, Equatable {
    let id: String // yyyy-MM-dd
    let date: Date
    let weekdayShort: String
    let isToday: Bool
    let totalMl: Int
    let waterMl: Int
    let fruitMl: Int
    let teaMl: Int
    let fruitCount: Int
    let teaCount: Int
    let excuseCount: Int
    let entries: [HydrationEntry]

    var progress: Double {
        min(1.0, Double(totalMl) / Double(HydrationDayRecord.dailyGoalMl))
    }

    var metGoal: Bool {
        totalMl >= HydrationDayRecord.dailyGoalMl
    }

    var litersFormatted: String {
        String(format: "%.2f L", Double(totalMl) / 1000.0)
    }
}

struct WeeklyAnalyticsSummary: Equatable {
    let days: [DailyAnalyticsPoint]

    var totalMl: Int { days.reduce(0) { $0 + $1.totalMl } }
    var waterMl: Int { days.reduce(0) { $0 + $1.waterMl } }
    var fruitMl: Int { days.reduce(0) { $0 + $1.fruitMl } }
    var teaMl: Int { days.reduce(0) { $0 + $1.teaMl } }
    var totalFruits: Int { days.reduce(0) { $0 + $1.fruitCount } }
    var totalTeas: Int { days.reduce(0) { $0 + $1.teaCount } }
    var totalExcuses: Int { days.reduce(0) { $0 + $1.excuseCount } }
    var goalDaysHit: Int { days.filter(\.metGoal).count }
    var dailyAverageMl: Int { days.isEmpty ? 0 : totalMl / days.count }

    var totalLitersFormatted: String {
        String(format: "%.2f L", Double(totalMl) / 1000.0)
    }

    var averageLitersFormatted: String {
        String(format: "%.2f L", Double(dailyAverageMl) / 1000.0)
    }

    var favoriteTea: String? {
        let teaEntries = days.flatMap(\.entries).filter { $0.category == .tea }
        guard !teaEntries.isEmpty else { return nil }
        let grouped = Dictionary(grouping: teaEntries, by: \.title)
        return grouped.max(by: { $0.value.count < $1.value.count })?.key
    }

    var favoriteFruit: String? {
        let fruitEntries = days.flatMap(\.entries).filter { $0.category == .fruit }
        guard !fruitEntries.isEmpty else { return nil }
        let grouped = Dictionary(grouping: fruitEntries, by: \.title)
        return grouped.max(by: { $0.value.count < $1.value.count })?.key
    }
}
