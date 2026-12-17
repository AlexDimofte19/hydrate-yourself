import SwiftUI
import WatchKit

struct WatchContentView: View {
    @ObservedObject var store: HydrationStore
    @State private var lastExcuseId: String?

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 12) {
                    // Section 1: Battery Bottle + main Little Sip bar right under it
                    bottleSection

                    Divider()
                        .overlay(MayaTheme.sagePrimary.opacity(0.35))
                        .padding(.horizontal, 6)

                    // Section 2: All 4 Water options in a list matching Fruits & Teas
                    waterSection

                    Divider()
                        .overlay(MayaTheme.sagePrimary.opacity(0.35))
                        .padding(.horizontal, 6)

                    // Section 3: Fruits list
                    fruitSection

                    Divider()
                        .overlay(MayaTheme.sagePrimary.opacity(0.35))
                        .padding(.horizontal, 6)

                    // Section 4: Teas (+/-) & Excuse button
                    teaAndExcuseSection
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 12)
            }
            .background(MayaTheme.watchBackground.ignoresSafeArea())

            if let toast = store.activeToast {
                watchToastOverlay(toast)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    .zIndex(10)
            }
        }
    }

    // MARK: - Section 1: Battery Bottle + Little Sip Hero Bar

    private var bottleSection: some View {
        VStack(spacing: 8) {
            BatteryBottleView(
                totalMl: store.todayRecord.totalMl,
                goalMl: HydrationDayRecord.dailyGoalMl,
                isCompact: true
            )

            // Main quick bar right under the bottle: Little Sip (💧 +25 ml)
            Button {
                WKInterfaceDevice.current().play(.success)
                if let sip = WaterOption.all.first(where: { $0.id == "small_sip" }) {
                    store.addWater(sip)
                }
            } label: {
                HStack(spacing: 5) {
                    Text("💧")
                        .font(.system(size: 14))
                    Text("Little Sip")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                    Text("(+25 ml)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(MayaTheme.aquaFoam)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 2)

            Text("scroll for more ↓")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.sageLight.opacity(0.75))
        }
        .padding(.top, 2)
    }

    // MARK: - Section 2: Water List (matching Fruits & Teas)

    private var waterSection: some View {
        VStack(spacing: 6) {
            Text("Water 💧")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.sageLight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)

            ForEach(WaterOption.all) { option in
                Button {
                    WKInterfaceDevice.current().play(.success)
                    store.addWater(option)
                } label: {
                    HStack(spacing: 8) {
                        Text(option.emoji)
                            .font(.system(size: 20))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(option.name)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("+\(option.ml) ml")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaLight)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(MayaTheme.watchCard)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Section 3: Cute Fruit Menu

    private var fruitSection: some View {
        VStack(spacing: 6) {
            Text("Fruits 🌿")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.sageLight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)

            ForEach(FruitItem.all) { fruit in
                Button {
                    WKInterfaceDevice.current().play(.success)
                    store.addFruit(fruit)
                } label: {
                    HStack(spacing: 8) {
                        Text(fruit.emoji)
                            .font(.system(size: 20))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(fruit.name)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("+\(fruit.ml) ml")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(MayaTheme.aquaLight)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(MayaTheme.watchCard)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Section 4: Tea (+/-) & Shuffled Excuse

    private var teaAndExcuseSection: some View {
        VStack(spacing: 7) {
            Text("Tea Cups 🍵")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.sageLight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)

            ForEach(TeaItem.all) { tea in
                let count = store.teaCount(for: tea)
                HStack(spacing: 5) {
                    Text(tea.emoji)
                        .font(.system(size: 16))
                    Text(shortTeaName(tea))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Spacer(minLength: 2)
                    Button {
                        WKInterfaceDevice.current().play(.click)
                        store.removeTea(tea)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(count > 0 ? MayaTheme.sageLight : .gray.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                    .disabled(count == 0)

                    Text("\(count)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(minWidth: 13)

                    Button {
                        WKInterfaceDevice.current().play(.success)
                        store.addTea(tea)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(MayaTheme.aquaPrimary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(MayaTheme.watchCard)
                )
            }

            Button {
                WKInterfaceDevice.current().play(.notification)
                let pool = ExcuseItem.all.filter { $0.id != lastExcuseId }
                if let excuse = (pool.isEmpty ? ExcuseItem.all : pool).randomElement() {
                    lastExcuseId = excuse.id
                    store.logExcuse(excuse)
                }
            } label: {
                HStack(spacing: 6) {
                    Text("😠")
                    Text("Make an excuse")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MayaTheme.creamBackground)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(MayaTheme.terracotta.opacity(0.85))
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
    }

    private func shortTeaName(_ tea: TeaItem) -> String {
        switch tea.id {
        case "peppermint": return "Peppermint"
        case "matcha": return "Matcha"
        case "chamomile": return "Chamomile"
        case "fruit_tea": return "Berry"
        default: return "Grn/Blk"
        }
    }

    private func watchToastOverlay(_ toast: FeedbackToast) -> some View {
        VStack(spacing: 5) {
            Text(toast.emoji)
                .font(.system(size: 26))
            Text(toast.message)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(4)
            if let delta = toast.deltaText {
                Text(delta)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(MayaTheme.aquaFoam)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MayaTheme.watchCard.opacity(0.97))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(toast.isExcuse ? MayaTheme.terracotta : MayaTheme.aquaPrimary, lineWidth: 2)
                )
        )
        .padding(.horizontal, 6)
        .onTapGesture {
            store.dismissToast()
        }
    }
}
