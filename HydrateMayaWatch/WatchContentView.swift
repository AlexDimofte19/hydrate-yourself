import SwiftUI
import WatchKit

struct WatchContentView: View {
    @ObservedObject var store: HydrationStore
    @State private var lastExcuseId: String?

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 12) {
                    // Section 1: Battery Bottle + Quick Water
                    bottleSection

                    Divider()
                        .overlay(MayaTheme.sagePrimary.opacity(0.35))
                        .padding(.horizontal, 6)

                    // Section 2: Scroll down for Fruits
                    fruitSection

                    Divider()
                        .overlay(MayaTheme.sagePrimary.opacity(0.35))
                        .padding(.horizontal, 6)

                    // Section 3: Scroll again for Teas (+/-) & Soup Excuse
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

    // MARK: - Section 1: Battery Bottle + Quick Sip

    private var bottleSection: some View {
        VStack(spacing: 8) {
            BatteryBottleView(
                totalMl: store.todayRecord.totalMl,
                goalMl: HydrationDayRecord.dailyGoalMl,
                isCompact: true
            )

            // Quick tap row: Little Sip (💧 25 ml) & Glass (🥛 200 ml)
            HStack(spacing: 6) {
                watchWaterPill(optionId: "small_sip", label: "25 ml", primary: false)
                watchWaterPill(optionId: "glass", label: "200 ml", primary: true)
            }
            .padding(.horizontal, 2)

            // Secondary row: Half a Glass (🫧 100 ml) & Full Bottle (🧴 500 ml)
            HStack(spacing: 6) {
                watchWaterPill(optionId: "half_glass", label: "100 ml", primary: false)
                watchWaterPill(optionId: "bottle", label: "500 ml", primary: false)
            }
            .padding(.horizontal, 2)

            Text("scroll for fruits & tea ↓")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(MayaTheme.sageLight.opacity(0.75))
        }
        .padding(.top, 2)
    }

    private func watchWaterPill(optionId: String, label: String, primary: Bool) -> some View {
        let option = WaterOption.all.first(where: { $0.id == optionId })
        return Button {
            WKInterfaceDevice.current().play(.success)
            if let option {
                store.addWater(option)
            }
        } label: {
            HStack(spacing: 3) {
                Text(option?.emoji ?? "💧")
                    .font(.system(size: 13))
                Text("+\(label)")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(
                        primary
                            ? AnyShapeStyle(LinearGradient(
                                colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            : AnyShapeStyle(MayaTheme.watchCard)
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(
                                primary ? Color.clear : MayaTheme.aquaPrimary.opacity(0.45),
                                lineWidth: 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Section 2: Cute Fruit Menu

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

    // MARK: - Section 3: Tea (+/-) & Soup Excuse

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
