import SwiftUI
import UIKit

/// Phone-only weekly analytics page revealed by swiping left from Maya's bottle screen.
/// Lets Alex inspect the last 7 days of hydration habits, AirDrop/export CSV or JSON to his Mac,
/// and refresh/clear analytics for a fresh week.
struct WeeklyAnalyticsView: View {
    @ObservedObject var store: HydrationStore
    let onSwipeBackToBottle: () -> Void

    @State private var selectedDayId: String?
    @State private var showingRefreshConfirm = false
    @State private var csvExportURL: URL?
    @State private var jsonExportURL: URL?

    private let impactLight = UIImpactFeedbackGenerator(style: .light)

    private var summary: WeeklyAnalyticsSummary {
        store.weeklyAnalytics
    }

    private var selectedDay: DailyAnalyticsPoint? {
        if let id = selectedDayId, let match = summary.days.first(where: { $0.id == id }) {
            return match
        }
        return summary.days.last // Today by default
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                headerBar

                // Hero KPI summary card
                weeklyHighlightsCard

                // 7-day aqua bar chart
                sevenDayChartCard

                // Selected day detail breakdown
                if let day = selectedDay {
                    selectedDayCard(day)
                }

                // Weekly habits breakdown (Water, Fruits, Teas, Favorites)
                weeklyBreakdownCard

                // Mac Download / Export + Refresh Analytics tools
                exportAndRefreshCard

                Spacer(minLength: 28)
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
        }
        .onAppear {
            store.refreshForTodayIfNeeded()
            regenerateExports()
        }
        .onChange(of: store.dailyHistory) { _, _ in
            regenerateExports()
        }
        .confirmationDialog(
            "Refresh Maya's Analytics?",
            isPresented: $showingRefreshConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear Past Days (Keep Today)", role: .destructive) {
                store.refreshAnalytics(includeToday: false)
                regenerateExports()
            }
            Button("Clear Entire Week (Including Today)", role: .destructive) {
                store.refreshAnalytics(includeToday: true)
                regenerateExports()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Make sure you've exported the CSV or JSON to your Mac first!")
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("last 7 days")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(MayaTheme.forestText)
                    Text("📊")
                        .font(.system(size: 22))
                }
                Text("Maya's weekly hydration habits")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(MayaTheme.mutedLeafText)
            }

            Spacer()

            Button {
                impactLight.impactOccurred()
                onSwipeBackToBottle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .bold))
                    Text("Bottle 💧")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(MayaTheme.forestText)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(MayaTheme.beigeCard)
                        .overlay(Capsule().strokeBorder(MayaTheme.warmBorder, lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Weekly KPI Highlights

    private var weeklyHighlightsCard: some View {
        HStack(spacing: 10) {
            kpiTile(
                emoji: "🌊",
                value: summary.totalLitersFormatted,
                label: "7-Day Total",
                accent: true
            )
            kpiTile(
                emoji: "💧",
                value: summary.averageLitersFormatted,
                label: "Daily Avg",
                accent: false
            )
            kpiTile(
                emoji: "👑",
                value: "\(summary.goalDaysHit) / 7",
                label: "2L Days",
                accent: false
            )
        }
    }

    private func kpiTile(emoji: String, value: String, label: String, accent: Bool) -> some View {
        VStack(spacing: 4) {
            Text(emoji)
                .font(.system(size: 20))
            Text(value)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundStyle(accent ? .white : MayaTheme.forestText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(accent ? MayaTheme.aquaFoam : MayaTheme.mutedLeafText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    accent
                        ? AnyShapeStyle(LinearGradient(
                            colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        : AnyShapeStyle(Color.white.opacity(0.9))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(accent ? Color.clear : MayaTheme.warmBorder.opacity(0.9), lineWidth: 1)
                )
        )
        .shadow(color: (accent ? MayaTheme.aquaPrimary : MayaTheme.sagePrimary).opacity(0.14), radius: 8, y: 4)
    }

    // MARK: - 7-Day Bar Chart

    private var sevenDayChartCard: some View {
        let maxMl = max(HydrationDayRecord.dailyGoalMl, summary.days.map(\.totalMl).max() ?? 2000)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Daily Water Counter")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(MayaTheme.forestText)
                Spacer()
                Text("Goal: 2.0 L 🌿")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(MayaTheme.sagePrimary)
            }

            ZStack(alignment: .bottom) {
                // Dashed 2.0 L goal reference line
                GeometryReader { geo in
                    let goalRatio = CGFloat(HydrationDayRecord.dailyGoalMl) / CGFloat(max(maxMl, 1))
                    let chartHeight = geo.size.height - 46 // room for labels
                    let lineY = max(14, chartHeight * (1.0 - goalRatio) + 18)

                    Path { path in
                        path.move(to: CGPoint(x: 0, y: lineY))
                        path.addLine(to: CGPoint(x: geo.size.width, y: lineY))
                    }
                    .stroke(
                        MayaTheme.sagePrimary.opacity(0.45),
                        style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])
                    )
                }
                .allowsHitTesting(false)

                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(summary.days) { day in
                        let isSelected = selectedDay?.id == day.id
                        let barRatio = CGFloat(day.totalMl) / CGFloat(max(maxMl, 1))
                        let barHeight = max(day.totalMl > 0 ? 12 : 5, 128 * barRatio)

                        Button {
                            impactLight.impactOccurred()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                                selectedDayId = day.id
                            }
                        } label: {
                            VStack(spacing: 5) {
                                Text(day.metGoal ? "👑" : (day.totalMl > 0 ? shortLiters(day.totalMl) : "0"))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? MayaTheme.aquaDeep : MayaTheme.mutedLeafText)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)

                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(
                                        day.totalMl == 0
                                            ? AnyShapeStyle(MayaTheme.warmBorder.opacity(0.45))
                                            : (isSelected
                                                ? AnyShapeStyle(LinearGradient(colors: [MayaTheme.aquaLight, MayaTheme.aquaPrimary, MayaTheme.aquaDeep], startPoint: .top, endPoint: .bottom))
                                                : AnyShapeStyle(LinearGradient(colors: [MayaTheme.aquaLight.opacity(0.85), MayaTheme.aquaPrimary.opacity(0.85)], startPoint: .top, endPoint: .bottom)))
                                    )
                                    .frame(height: barHeight)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(
                                                isSelected ? MayaTheme.forestText.opacity(0.45) : Color.clear,
                                                lineWidth: 2
                                            )
                                    )

                                Text(day.isToday ? "Today" : day.weekdayShort)
                                    .font(.system(size: 11, weight: isSelected ? .black : .semibold, design: .rounded))
                                    .foregroundStyle(isSelected ? MayaTheme.forestText : MayaTheme.mutedLeafText)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 184)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(MayaTheme.beigeCard.opacity(0.8))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(MayaTheme.warmBorder, lineWidth: 1.5)
                )
        )
    }

    // MARK: - Selected Day Detail Card

    private func selectedDayCard(_ day: DailyAnalyticsPoint) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(day.isToday ? "Today's Breakdown" : "\(day.weekdayShort) (\(day.id))")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(MayaTheme.forestText)
                Spacer()
                Text("\(day.totalMl) ml")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(MayaTheme.aquaDeep)
            }

            HStack(spacing: 8) {
                sourceChip(emoji: "💧", title: "Water", detail: "\(day.waterMl) ml")
                sourceChip(emoji: "🥭", title: "Fruit", detail: "\(day.fruitMl) ml")
                sourceChip(emoji: "🍵", title: "Tea", detail: "\(day.teaMl) ml")
            }
        }
        .padding(14)
        .background(cardBackground)
    }

    private func sourceChip(emoji: String, title: String, detail: String) -> some View {
        VStack(spacing: 2) {
            Text("\(emoji) \(detail)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.forestText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.mutedLeafText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(MayaTheme.creamBackground)
        )
    }

    // MARK: - Weekly Habits Breakdown

    private var weeklyBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Weekly Habits 🪴")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.forestText)

            habitRow(emoji: "💧", label: "Pure water", value: "\(summary.waterMl) ml")
            habitRow(emoji: "🥭", label: "From fruits (\(summary.totalFruits))", value: "\(summary.fruitMl) ml")
            habitRow(emoji: "🍵", label: "From teas (\(summary.totalTeas) cups)", value: "\(summary.teaMl) ml")

            if let favTea = summary.favoriteTea {
                habitRow(emoji: "🌿", label: "Top tea this week", value: favTea)
            }
            if let favFruit = summary.favoriteFruit {
                habitRow(emoji: "✨", label: "Top fruit this week", value: favFruit)
            }
            if summary.totalExcuses > 0 {
                habitRow(emoji: "😠", label: "Soup mercy excuses", value: "\(summary.totalExcuses)")
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private func habitRow(emoji: String, label: String, value: String) -> some View {
        HStack {
            Text("\(emoji) \(label)")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.mutedLeafText)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.forestText)
        }
    }

    // MARK: - Download to Mac & Refresh Analytics Card

    private var exportAndRefreshCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Alex's Mac Sync & Refresh 💻")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(MayaTheme.forestText)
                Text("AirDrop or save her weekly habits to your Mac, then refresh analytics for a fresh week.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(MayaTheme.mutedLeafText)
            }

            HStack(spacing: 10) {
                if let csvURL = csvExportURL {
                    ShareLink(
                        item: csvURL,
                        subject: Text("Maya Weekly Hydration Analytics (CSV)"),
                        message: Text("Maya's last 7 days of hydration habits 🪴💧")
                    ) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down.doc.fill")
                            Text("Export CSV")
                        }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(LinearGradient(colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep], startPoint: .leading, endPoint: .trailing))
                        )
                    }
                }

                if let jsonURL = jsonExportURL {
                    ShareLink(
                        item: jsonURL,
                        subject: Text("Maya Weekly Hydration Data (JSON)"),
                        message: Text("Full timestamped hydration log for Maya 🪴💧")
                    ) {
                        HStack(spacing: 6) {
                            Image(systemName: "curlybraces")
                            Text("Export JSON")
                        }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(MayaTheme.forestText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(MayaTheme.sageLight)
                        )
                    }
                }
            }

            Button {
                impactLight.impactOccurred()
                showingRefreshConfirm = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.clockwise")
                    Text("Refresh Analytics for New Week")
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.terracotta)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(MayaTheme.creamBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(MayaTheme.terracotta.opacity(0.45), lineWidth: 1.5)
                        )
                )
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(cardBackground)
    }

    private func regenerateExports() {
        csvExportURL = store.exportWeeklyCSVFile()
        jsonExportURL = store.exportWeeklyJSONFile()
    }

    private func shortLiters(_ ml: Int) -> String {
        if ml >= 1000 {
            return String(format: "%.1fL", Double(ml) / 1000.0)
        }
        return "\(ml)"
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Color.white.opacity(0.92))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(MayaTheme.warmBorder.opacity(0.85), lineWidth: 1)
            )
            .shadow(color: MayaTheme.sagePrimary.opacity(0.08), radius: 6, y: 3)
    }
}
