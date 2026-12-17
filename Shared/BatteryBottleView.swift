import SwiftUI

/// Smooth animated cartoon water wave shape used inside the battery-shaped water bottle.
struct WaterWaveShape: Shape {
    var progress: Double
    var waveHeight: CGFloat
    var phase: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(progress, phase) }
        set {
            progress = newValue.first
            phase = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let clampedProgress = max(0.0, min(1.0, progress))
        guard clampedProgress > 0.001 else {
            return path
        }

        let waterTopY = rect.height * (1.0 - clampedProgress)
        let amplitude = clampedProgress >= 0.995 ? 2.0 : waveHeight

        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: waterTopY))

        let step: CGFloat = 2
        var x: CGFloat = 0
        while x <= rect.width {
            let relativeX = Double(x / max(rect.width, 1))
            let sine = sin(relativeX * .pi * 2.0 + phase)
            let y = waterTopY + CGFloat(sine) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
            x += step
        }

        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

/// Big cartoon battery-shaped water bottle that fills up to 2.0 L with animated aqua waves & bubbles.
struct BatteryBottleView: View {
    let totalMl: Int
    let goalMl: Int
    var isCompact: Bool = false

    private var progress: Double {
        min(1.0, max(0.0, Double(totalMl) / Double(max(goalMl, 1))))
    }

    private var percent: Int {
        Int((Double(totalMl) / Double(max(goalMl, 1)) * 100.0).rounded())
    }

    private var mood: (face: String, caption: String) {
        HydrationMessages.bottleMoodText(for: progress)
    }

    private var bottleWidth: CGFloat { isCompact ? 86 : 168 }
    private var bottleHeight: CGFloat { isCompact ? 116 : 244 }
    private var cornerRadius: CGFloat { isCompact ? 20 : 34 }

    var body: some View {
        VStack(spacing: isCompact ? 6 : 12) {
            ZStack {
                // Cozy botanical leaves peeking behind the bottle on iPhone
                if !isCompact {
                    botanicalAccents
                }

                VStack(spacing: 0) {
                    // Battery terminal / bottle cap
                    ZStack {
                        RoundedRectangle(cornerRadius: isCompact ? 5 : 9, style: .continuous)
                            .fill(MayaTheme.sagePrimary)
                            .frame(width: isCompact ? 34 : 64, height: isCompact ? 9 : 16)
                        RoundedRectangle(cornerRadius: isCompact ? 4 : 7, style: .continuous)
                            .fill(Color.white.opacity(0.28))
                            .frame(width: isCompact ? 18 : 34, height: isCompact ? 3 : 5)
                            .offset(y: isCompact ? -1.5 : -2.5)
                    }
                    .padding(.bottom, isCompact ? 3 : 4)

                    // Battery body holding the animated cartoon aqua water
                    ZStack {
                        // Outer soft glass / beige-tinted vessel
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(isCompact ? MayaTheme.watchCard : Color.white.opacity(0.75))

                        // Animated cartoon aqua waves & rising bubbles
                        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                            let t = timeline.date.timeIntervalSinceReferenceDate
                            ZStack {
                                // Back wave (lighter aqua)
                                WaterWaveShape(
                                    progress: progress,
                                    waveHeight: isCompact ? 3.5 : 6.5,
                                    phase: t * 2.1 + 1.4
                                )
                                .fill(MayaTheme.aquaLight.opacity(0.65))

                                // Front wave (rich cartoon aqua gradient)
                                WaterWaveShape(
                                    progress: progress,
                                    waveHeight: isCompact ? 4.0 : 7.5,
                                    phase: t * 2.8
                                )
                                .fill(MayaTheme.waterGradient)

                                // Cartoon bubbles rising inside the filled region
                                if progress > 0.08 {
                                    bubbleLayer(time: t)
                                }
                            }
                            .animation(.spring(response: 0.65, dampingFraction: 0.78), value: progress)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius - (isCompact ? 3 : 5), style: .continuous))
                        .padding(isCompact ? 3 : 5)

                        // Cartoon glossy highlight on left side of bottle
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.white.opacity(isCompact ? 0.25 : 0.42))
                            .frame(width: isCompact ? 5 : 10, height: bottleHeight * 0.56)
                            .offset(x: -bottleWidth * 0.34, y: -bottleHeight * 0.04)

                        // Measurement tick marks (0.5L, 1.0L, 1.5L, 2.0L) on iPhone
                        if !isCompact {
                            measurementMarks
                        }

                        // Cute expressive face + ml readout right on the bottle
                        VStack(spacing: isCompact ? 1 : 4) {
                            Text(mood.face)
                                .font(.system(size: isCompact ? 22 : 34))
                                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)

                            Text("\(percent)%")
                                .font(.system(size: isCompact ? 17 : 28, weight: .heavy, design: .rounded))
                                .foregroundStyle(
                                    progress > 0.52
                                        ? Color.white
                                        : (isCompact ? Color.white : MayaTheme.forestText)
                                )
                                .shadow(color: progress > 0.52 ? MayaTheme.aquaDeep.opacity(0.45) : .clear, radius: 3, y: 1)

                            if !isCompact {
                                Text("\(totalMl) / \(goalMl) ml")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 3)
                                    .background(
                                        Capsule()
                                            .fill(MayaTheme.creamBackground.opacity(0.88))
                                    )
                                    .foregroundStyle(MayaTheme.forestText)
                            }
                        }

                        // Battery frame outline
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                progress >= 1.0 ? MayaTheme.aquaPrimary : MayaTheme.sagePrimary,
                                lineWidth: isCompact ? 3 : 4.5
                            )
                    }
                    .frame(width: bottleWidth, height: bottleHeight)
                    .shadow(
                        color: (progress >= 1.0 ? MayaTheme.aquaPrimary : MayaTheme.sagePrimary).opacity(0.22),
                        radius: isCompact ? 6 : 16,
                        y: isCompact ? 3 : 8
                    )
                }
            }

            // Caption below bottle
            if isCompact {
                Text("\(totalMl) / 2000 ml")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(MayaTheme.aquaLight)
            } else {
                Text(mood.caption)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(MayaTheme.mutedLeafText)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var measurementMarks: some View {
        VStack {
            markRow("2.0L")
            Spacer()
            markRow("1.5L")
            Spacer()
            markRow("1.0L")
            Spacer()
            markRow("0.5L")
            Spacer()
        }
        .padding(.vertical, 18)
        .padding(.trailing, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .allowsHitTesting(false)
    }

    private func markRow(_ label: String) -> some View {
        HStack(spacing: 4) {
            Spacer()
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(MayaTheme.forestText.opacity(0.55))
            Capsule()
                .fill(MayaTheme.forestText.opacity(0.35))
                .frame(width: 8, height: 2)
        }
    }

    private var botanicalAccents: some View {
        ZStack {
            // Left cozy sage leaf
            Image(systemName: "leaf.fill")
                .font(.system(size: 34))
                .foregroundStyle(MayaTheme.sagePrimary.opacity(0.55))
                .rotationEffect(.degrees(-38))
                .offset(x: -102, y: 74)

            Image(systemName: "leaf.fill")
                .font(.system(size: 22))
                .foregroundStyle(MayaTheme.sageLight)
                .rotationEffect(.degrees(-68))
                .offset(x: -94, y: 98)

            // Right cozy sage leaf + aqua sparkle
            Image(systemName: "leaf.fill")
                .font(.system(size: 30))
                .foregroundStyle(MayaTheme.sagePrimary.opacity(0.50))
                .rotationEffect(.degrees(44))
                .scaleEffect(x: -1, y: 1)
                .offset(x: 102, y: 66)

            Image(systemName: "sparkle")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(MayaTheme.aquaPrimary.opacity(0.75))
                .offset(x: 96, y: -78)

            Image(systemName: "drop.fill")
                .font(.system(size: 16))
                .foregroundStyle(MayaTheme.aquaLight.opacity(0.85))
                .offset(x: -96, y: -62)
        }
        .allowsHitTesting(false)
    }

    private func bubbleLayer(time: TimeInterval) -> some View {
        let specs: [(x: CGFloat, size: CGFloat, speed: Double, offset: Double)] = [
            (0.22, isCompact ? 5 : 9, 0.34, 0.0),
            (0.46, isCompact ? 4 : 7, 0.46, 0.35),
            (0.72, isCompact ? 6 : 11, 0.28, 0.65),
            (0.33, isCompact ? 3 : 6, 0.52, 0.80),
            (0.62, isCompact ? 4 : 8, 0.39, 0.18)
        ]

        return GeometryReader { geo in
            let waterTop = geo.size.height * (1.0 - progress)
            let waterSpan = max(geo.size.height - waterTop, 1)

            ForEach(0..<specs.count, id: \.self) { idx in
                let spec = specs[idx]
                let cycle = (time * spec.speed + spec.offset).truncatingRemainder(dividingBy: 1.0)
                let yPos = geo.size.height - (waterSpan * cycle)
                let wobble = sin(time * 2.5 + Double(idx)) * (isCompact ? 2.5 : 5.0)

                Circle()
                    .fill(MayaTheme.aquaFoam.opacity(0.55 * (1.0 - cycle * 0.5)))
                    .frame(width: spec.size, height: spec.size)
                    .position(
                        x: geo.size.width * spec.x + wobble,
                        y: max(waterTop + spec.size, yPos)
                    )
            }
        }
        .allowsHitTesting(false)
    }
}
