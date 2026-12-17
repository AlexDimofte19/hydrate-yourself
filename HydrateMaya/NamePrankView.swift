import SwiftUI
import UIKit

/// Playful onboarding screen that asks for her name, stops after 2 letters,
/// and reveals "just joking, i know you're Maya".
struct NamePrankView: View {
    @ObservedObject var store: HydrationStore
    @State private var typedName: String = ""
    @State private var prankTriggered: Bool = false
    @State private var floatUp: Bool = false
    @FocusState private var isNameFieldFocused: Bool

    var body: some View {
        ZStack {
            MayaTheme.cozyBackgroundGradient
                .ignoresSafeArea()

            // Subtle cozy botanical + aqua background bubbles
            backgroundDecor

            VStack(spacing: 24) {
                Spacer()

                // Cute bouncing water droplet + plant icon
                ZStack {
                    Circle()
                        .fill(MayaTheme.aquaFoam)
                        .frame(width: 118, height: 118)
                        .overlay(
                            Circle()
                                .strokeBorder(MayaTheme.aquaLight, lineWidth: 3)
                        )
                        .shadow(color: MayaTheme.aquaPrimary.opacity(0.22), radius: 14, y: 6)

                    Text(prankTriggered ? "😌" : "🪴")
                        .font(.system(size: 54))
                        .offset(y: floatUp ? -5 : 4)
                        .animation(
                            .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
                            value: floatUp
                        )

                    Text("💧")
                        .font(.system(size: 28))
                        .offset(x: 42, y: -36)
                        .rotationEffect(.degrees(floatUp ? 12 : -10))
                        .animation(
                            .easeInOut(duration: 1.4).repeatForever(autoreverses: true),
                            value: floatUp
                        )
                }

                if !prankTriggered {
                    VStack(spacing: 14) {
                        Text("welcome to your\nhydration buddy 🌿")
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundStyle(MayaTheme.forestText)
                            .multilineTextAlignment(.center)

                        Text("first things first — what's your name?")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(MayaTheme.mutedLeafText)

                        TextField("type your name...", text: $typedName)
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(MayaTheme.forestText)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 16)
                            .padding(.horizontal, 20)
                            .background(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                                            .strokeBorder(MayaTheme.sagePrimary.opacity(0.55), lineWidth: 2)
                                    )
                            )
                            .shadow(color: MayaTheme.sagePrimary.opacity(0.12), radius: 10, y: 4)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.words)
                            .focused($isNameFieldFocused)
                            .padding(.horizontal, 28)
                            .padding(.top, 8)
                            .onChange(of: typedName) { _, newValue in
                                let letterCount = newValue.filter { !$0.isWhitespace }.count
                                if letterCount >= 2 && !prankTriggered {
                                    triggerPrank()
                                }
                            }
                    }
                    .transition(.asymmetric(
                        insertion: .opacity,
                        removal: .scale(scale: 0.9).combined(with: .opacity)
                    ))
                } else {
                    VStack(spacing: 16) {
                        Text("just joking,\ni know you're Maya")
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundStyle(MayaTheme.forestText)
                            .multilineTextAlignment(.center)

                        Text("the cutest slightly-dehydrated plant mom in town 🪴💦\n(and no, soup still doesn't count as water)")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundStyle(MayaTheme.mutedLeafText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)

                        Button {
                            finishOnboarding()
                        } label: {
                            HStack(spacing: 8) {
                                Text("fine, let's hydrate")
                                Text("💧")
                            }
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [MayaTheme.aquaPrimary, MayaTheme.aquaDeep],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                            .shadow(color: MayaTheme.aquaPrimary.opacity(0.35), radius: 12, y: 6)
                        }
                        .padding(.horizontal, 36)
                        .padding(.top, 10)
                    }
                    .transition(.scale(scale: 0.78).combined(with: .opacity))
                }

                Spacer()
                Spacer()
            }
        }
        .onAppear {
            floatUp = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                if !prankTriggered {
                    isNameFieldFocused = true
                }
            }
        }
    }

    private func triggerPrank() {
        isNameFieldFocused = false
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
            prankTriggered = true
        }
    }

    private func finishOnboarding() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
        Task {
            _ = await NotificationManager.shared.requestPermissionAndSchedule()
        }
        withAnimation(.spring(response: 0.48, dampingFraction: 0.82)) {
            store.hasCompletedNamePrank = true
        }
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
