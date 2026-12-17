import SwiftUI
import UIKit

enum MenuTab: String, CaseIterable, Identifiable {
    case water = "Water"
    case fruits = "Fruits"
    case teas = "Teas"
    case excuses = "Excuses"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .water: return "💧"
        case .fruits: return "🥭"
        case .teas: return "🍵"
        case .excuses: return "😠"
        }
    }
}

struct MainHydrationView: View {
    @ObservedObject var store: HydrationStore
    @ObservedObject var notifications: NotificationManager
    @State private var selectedTab: MenuTab = .water
    @State private var showingSettings = false

    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let notifyHaptic = UINotificationFeedbackGenerator()

    var body: some View {
        ZStack(alignment: .top) {
            MayaTheme.cozyBackgroundGradient
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    headerBar

                    // Hero Battery-Shaped Water Bottle (up to 2.0 L)
                    bottleCard

                    // Cute Menu Selector (Water, Fruits, Teas, Excuses)
                    menuTabStrip

                    // Active Menu Content
                    Group {
                        switch selectedTab {
                        case .water:
                            waterMenuSection
                        case .fruits:
                            fruitMenuSection
                        case .teas:
                            teaMenuSection
                        case .excuses:
                            excuseMenuSection
                        }
                    }
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: selectedTab)

                    // Today's Hydration Log
                    todayLogSection

                    Spacer(minLength: 28)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
            }

            // Floating Encouraging Cute Message Toast
            if let toast = store.activeToast {
                toastBanner(toast)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheetView(store: store, notifications: notifications)
        }
        .onAppear {
            store.refreshForTodayIfNeeded()
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("hi Maya")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(MayaTheme.forestText)
                    Text("🪴")
                        .font(.system(size: 24))
                }
                Text("daily goal: 2.0 L • water the snacc")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(MayaTheme.mutedLeafText)
            }

            Spacer()

            if store.streakDays > 0 {
                HStack(spacing: 4) {
                    Text("🌿")
                    Text("\(store.streakDays)d")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(MayaTheme.forestText)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Capsule().fill(MayaTheme.sageLight))
            }

            Button {
                impactLight.impactOccurred()
                showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(MayaTheme.forestText)
                    .padding(11)
                    .background(
                        Circle()
                            .fill(MayaTheme.beigeCard)
                            .overlay(Circle().strokeBorder(MayaTheme.warmBorder, lineWidth: 1))
                    )
            }
            .accessibilityLabel("Hydration settings")
        }
    }

    // MARK: - Big Battery-Shaped Water Bottle Card

    private var bottleCard: some View {
        VStack(spacing: 14) {
            BatteryBottleView(
                totalMl: store.todayRecord.totalMl,
                goalMl: HydrationDayRecord.dailyGoalMl,
                isCompact: false
            )

            // Quick stats strip
            HStack(spacing: 10) {
                miniStatPill(
                    emoji: "💧",
                    label: "Water",
                    value: "\(store.todayRecord.glassCount)"
                )
                miniStatPill(
                    emoji: "🥭",
                    label: "Fruits",
                    value: "\(store.todayRecord.entries.filter { $0.category == .fruit }.count)"
                )
                miniStatPill(
                    emoji: "🍵",
                    label: "Teas",
                    value: "\(store.todayRecord.totalTeaCups)"
                )
                miniStatPill(
                    emoji: "🎯",
                    label: "Left",
                    value: remainingText
                )
            }
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(MayaTheme.beigeCard.opacity(0.75))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .strokeBorder(MayaTheme.warmBorder.opacity(0.9), lineWidth: 1.5)
                )
        )
    }

    private var remainingText: String {
        let left = max(0, HydrationDayRecord.dailyGoalMl - store.todayRecord.totalMl)
        return left == 0 ? "done!" : "\(left) ml"
    }

    private func miniStatPill(emoji: String, label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text("\(emoji) \(value)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.forestText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.mutedLeafText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(MayaTheme.creamBackground.opacity(0.9))
        )
    }

    // MARK: - Menu Tab Strip

    private var menuTabStrip: some View {
        HStack(spacing: 8) {
            ForEach(MenuTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    impactLight.impactOccurred()
                    selectedTab = tab
                } label: {
                    VStack(spacing: 3) {
                        Text(tab.emoji)
                            .font(.system(size: 18))
                        Text(tab.rawValue)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(isSelected ? .white : MayaTheme.forestText)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isSelected ? MayaTheme.aquaPrimary : MayaTheme.beigeCard)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? MayaTheme.aquaDeep.opacity(0.35) : MayaTheme.warmBorder,
                                        lineWidth: 1
                                    )
                            )
                    )
                    .shadow(
                        color: isSelected ? MayaTheme.aquaPrimary.opacity(0.28) : .clear,
                        radius: 8,
                        y: 4
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Water Menu

    private var waterMenuSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Quick tap card: Little Sip (💧 25 ml) & Glass of Water (🥛 200 ml)
            HStack(spacing: 10) {
                Button {
                    impactLight.impactOccurred()
                    if let sip = WaterOption.all.first(where: { $0.id == "small_sip" }) {
                        store.addWater(sip)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("💧")
                            .font(.system(size: 18))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Little Sip")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                            Text("+25 ml")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaDeep)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 10)
                    .background(cardBackground(highlight: true))
                }
                .buttonStyle(.plain)

                Button {
                    impactMedium.impactOccurred()
                    if let glass = WaterOption.all.first(where: { $0.id == "glass" }) {
                        store.addWater(glass)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("🥛")
                            .font(.system(size: 18))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Glass")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("+200 ml")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaFoam)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                }
                .buttonStyle(.plain)

                stepperButton(symbol: "minus", disabled: store.todayRecord.glassCount == 0) {
                    impactLight.impactOccurred()
                    store.removeLastWater()
                }
            }

            // 2x2 grid of cute water sizes
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(WaterOption.all) { option in
                    Button {
                        impactMedium.impactOccurred()
                        store.addWater(option)
                    } label: {
                        VStack(spacing: 6) {
                            Text(option.emoji)
                                .font(.system(size: 32))
                            Text(option.name)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                            Text(option.subtitle)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(MayaTheme.mutedLeafText)
                            Text("+\(option.ml) ml")
                                .font(.system(size: 12, weight: .heavy, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaDeep)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(MayaTheme.aquaFoam))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 8)
                        .background(cardBackground())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Cute Fruit Menu (Apple, Banana, Dragonfruit, Mango, Kiwi)

    private var fruitMenuSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("nature's sneaky water snacks 🌿")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.mutedLeafText)
                .padding(.leading, 4)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(FruitItem.all) { fruit in
                    Button {
                        impactMedium.impactOccurred()
                        store.addFruit(fruit)
                    } label: {
                        VStack(spacing: 6) {
                            Text(fruit.emoji)
                                .font(.system(size: 36))
                            Text(fruit.name)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                            Text(fruit.cuteTagline)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(MayaTheme.mutedLeafText)
                            HStack(spacing: 4) {
                                Text("+\(fruit.ml) ml")
                                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                                    .foregroundStyle(MayaTheme.aquaDeep)
                                Text("• \(fruit.waterPercent)")
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .foregroundStyle(MayaTheme.mutedLeafText)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(MayaTheme.sageLight.opacity(0.85)))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 8)
                        .background(cardBackground())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Teas Menu (+/- to add or remove cups drunk)

    private var teaMenuSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("add or remove cups drunk (+/-) — still drink real water tho 👀")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.mutedLeafText)
                .padding(.leading, 4)

            VStack(spacing: 10) {
                ForEach(TeaItem.all) { tea in
                    let count = store.teaCount(for: tea)
                    HStack(spacing: 12) {
                        Text(tea.emoji)
                            .font(.system(size: 30))
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(MayaTheme.sageLight.opacity(0.65)))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(tea.name)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                            Text("\(tea.note) • \(tea.ml) ml/cup")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(MayaTheme.mutedLeafText)
                        }

                        Spacer()

                        HStack(spacing: 10) {
                            stepperButton(symbol: "minus", disabled: count == 0) {
                                impactLight.impactOccurred()
                                store.removeTea(tea)
                            }
                            Text("\(count)")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundStyle(MayaTheme.forestText)
                                .frame(minWidth: 20)
                            stepperButton(symbol: "plus", disabled: false, accent: true) {
                                impactMedium.impactOccurred()
                                store.addTea(tea)
                            }
                        }
                    }
                    .padding(14)
                    .background(cardBackground())
                }
            }
        }
    }

    // MARK: - Excuses Corner (Soup, Morning Tea, Water Taste!)

    private var excuseMenuSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("go ahead, try one of your classic excuses 😌")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.mutedLeafText)
                .padding(.leading, 4)

            VStack(spacing: 10) {
                ForEach(ExcuseItem.all) { excuse in
                    Button {
                        notifyHaptic.notificationOccurred(.warning)
                        store.logExcuse(excuse)
                    } label: {
                        HStack(spacing: 12) {
                            Text(excuse.emoji)
                                .font(.system(size: 28))
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(MayaTheme.blush.opacity(0.65)))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("\"\(excuse.title)\"")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(MayaTheme.forestText)
                                Text(excuse.mercyMl > 0 ? "tap to plead your case (+\(excuse.mercyMl) ml mercy)" : "tap to get lovingly roasted")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(MayaTheme.mutedLeafText)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(MayaTheme.terracotta)
                        }
                        .padding(14)
                        .background(cardBackground())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Today's Log

    private var todayLogSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Today's Hydration Log 🪴")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(MayaTheme.forestText)
                Spacer()
                Text("\(store.todayRecord.litersFormatted) / 2.00 L")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(MayaTheme.aquaDeep)
            }

            if store.todayRecord.entries.isEmpty {
                HStack(spacing: 10) {
                    Text("🌵")
                        .font(.system(size: 24))
                    Text("nothing logged yet today — go take a tiny sip beby!")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(MayaTheme.mutedLeafText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(cardBackground())
            } else {
                VStack(spacing: 8) {
                    ForEach(store.todayRecord.entries.prefix(12)) { entry in
                        HStack(spacing: 10) {
                            Text(entry.emoji)
                                .font(.system(size: 20))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(entry.title)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(MayaTheme.forestText)
                                Text(entry.timestamp, style: .time)
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(MayaTheme.mutedLeafText)
                            }
                            Spacer()
                            Text("+\(entry.ml) ml")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaDeep)
                            Button {
                                impactLight.impactOccurred()
                                store.deleteEntry(entry)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(MayaTheme.warmBorder)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(cardBackground())
                    }
                }
            }
        }
    }

    // MARK: - Encouraging Toast Banner

    private func toastBanner(_ toast: FeedbackToast) -> some View {
        HStack(spacing: 12) {
            Text(toast.emoji)
                .font(.system(size: 28))

            VStack(alignment: .leading, spacing: 3) {
                Text(toast.message)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(toast.isCelebration ? .white : MayaTheme.forestText)
                    .fixedSize(horizontal: false, vertical: true)

                if let delta = toast.deltaText {
                    Text(delta)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            toast.isCelebration
                                ? MayaTheme.aquaFoam
                                : (toast.isExcuse ? MayaTheme.terracotta : MayaTheme.aquaDeep)
                        )
                }
            }

            Spacer(minLength: 4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    toast.isCelebration
                        ? AnyShapeStyle(LinearGradient(colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep], startPoint: .leading, endPoint: .trailing))
                        : AnyShapeStyle(Color.white.opacity(0.97))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(
                            toast.isExcuse ? MayaTheme.terracotta : MayaTheme.aquaPrimary,
                            lineWidth: 2
                        )
                )
        )
        .shadow(color: Color.black.opacity(0.12), radius: 14, y: 6)
        .onTapGesture {
            store.dismissToast()
        }
    }

    // MARK: - Reusable Styling Helpers

    private func stepperButton(
        symbol: String,
        disabled: Bool,
        accent: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .black))
                .foregroundStyle(disabled ? MayaTheme.warmBorder : (accent ? .white : MayaTheme.forestText))
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(disabled ? MayaTheme.beigeCard : (accent ? MayaTheme.aquaPrimary : MayaTheme.sageLight))
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func cardBackground(highlight: Bool = false) -> some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color.white.opacity(0.9))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(
                        highlight ? MayaTheme.aquaLight : MayaTheme.warmBorder.opacity(0.85),
                        lineWidth: highlight ? 1.8 : 1
                    )
            )
            .shadow(color: MayaTheme.sagePrimary.opacity(0.08), radius: 6, y: 3)
    }
}
