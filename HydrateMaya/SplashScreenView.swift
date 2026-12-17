import SwiftUI

/// Cozy temporary loading screen shown briefly when opening Hydrate Maya.
struct SplashScreenView: View {
    let onFinished: () -> Void

    @State private var floatUp: Bool = false
    @State private var loadProgress: CGFloat = 0.0
    @State private var didFinish: Bool = false

    var body: some View {
        ZStack {
            MayaTheme.cozyBackgroundGradient
                .ignoresSafeArea()

            backgroundDecor

            VStack(spacing: 24) {
                Spacer()

                // Cute floating plant + aqua droplet badge
                ZStack {
                    Circle()
                        .fill(MayaTheme.aquaFoam)
                        .frame(width: 122, height: 122)
                        .overlay(
                            Circle()
                                .strokeBorder(MayaTheme.aquaLight, lineWidth: 3)
                        )
                        .shadow(color: MayaTheme.aquaPrimary.opacity(0.22), radius: 14, y: 6)

                    Text("🪴")
                        .font(.system(size: 54))
                        .offset(y: floatUp ? -5 : 4)
                        .animation(
                            .easeInOut(duration: 1.6).repeatForever(autoreverses: true),
                            value: floatUp
                        )

                    Text("💧")
                        .font(.system(size: 30))
                        .offset(x: 42, y: -36)
                        .rotationEffect(.degrees(floatUp ? 12 : -10))
                        .animation(
                            .easeInOut(duration: 1.3).repeatForever(autoreverses: true),
                            value: floatUp
                        )
                }

                VStack(spacing: 12) {
                    Text("Hydrate Maya")
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .foregroundStyle(MayaTheme.forestText)
                        .multilineTextAlignment(.center)

                    Text("made for the cutest slightly dehydrated plant mom that really needs to hydrate more")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(MayaTheme.mutedLeafText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Cozy aqua loading bar
                VStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(MayaTheme.beigeCard)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(MayaTheme.warmBorder, lineWidth: 1)
                                )

                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [MayaTheme.aquaLight, MayaTheme.aquaPrimary, MayaTheme.aquaDeep],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(16, geo.size.width * loadProgress))
                        }
                    }
                    .frame(width: 190, height: 11)

                    Text("filling the bottle...")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(MayaTheme.sagePrimary)
                }
                .padding(.top, 10)

                Spacer()
                Spacer()
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            completeIfNeeded()
        }
        .onAppear {
            floatUp = true
            withAnimation(.easeInOut(duration: 2.3)) {
                loadProgress = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.55) {
                completeIfNeeded()
            }
        }
    }

    private func completeIfNeeded() {
        guard !didFinish else { return }
        didFinish = true
        onFinished()
    }

    private var backgroundDecor: some View {
        ZStack {
            Circle()
                .fill(MayaTheme.sageLight.opacity(0.45))
                .frame(width: 240, height: 240)
                .offset(x: -130, y: -270)

            Circle()
                .fill(MayaTheme.aquaFoam.opacity(0.7))
                .frame(width: 220, height: 220)
                .offset(x: 140, y: 260)

            Image(systemName: "leaf.fill")
                .font(.system(size: 56))
                .foregroundStyle(MayaTheme.sagePrimary.opacity(0.16))
                .rotationEffect(.degrees(25))
                .offset(x: 130, y: -240)

            Image(systemName: "leaf.fill")
                .font(.system(size: 48))
                .foregroundStyle(MayaTheme.sagePrimary.opacity(0.16))
                .rotationEffect(.degrees(-45))
                .offset(x: -135, y: 240)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
