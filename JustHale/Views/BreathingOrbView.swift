import SwiftUI

struct BreathingOrbView: View {
    let phase: BreathingPhase
    let expansion: Double
    let progress: Double?
    let title: String
    let subtitle: String
    let size: CGFloat

    var body: some View {
        let clampedExpansion = min(max(expansion, 0), 1)
        let innerScale = 0.56 + clampedExpansion * 0.34
        let color = Theme.color(for: phase)

        ZStack {
            // Outer ambient halo
            Circle()
                .fill(color.opacity(0.10 + clampedExpansion * 0.08))
                .frame(width: size, height: size)
                .scaleEffect(0.88 + clampedExpansion * 0.16)

            // Secondary soft petal ring
            Circle()
                .fill(color.opacity(0.16))
                .frame(width: size * 0.86, height: size * 0.86)
                .scaleEffect(0.76 + clampedExpansion * 0.22)

            // Track ring
            Circle()
                .stroke(color.opacity(0.18), lineWidth: 6)
                .frame(width: size * 0.94, height: size * 0.94)

            // Progress arc
            if let progress {
                Circle()
                    .trim(from: 0, to: min(max(progress, 0.001), 1))
                    .stroke(
                        color.gradient,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: size * 0.94, height: size * 0.94)
            }

            // Core glowing orb
            Circle()
                .fill(Theme.orbGradient(for: phase))
                .frame(width: size * 0.78, height: size * 0.78)
                .scaleEffect(innerScale)
                .shadow(color: color.opacity(0.35), radius: 24, x: 0, y: 10)

            // Center label
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: size * 0.125, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: max(13, size * 0.068), weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.90))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
            }
            .shadow(color: .black.opacity(0.18), radius: 4, x: 0, y: 1)
        }
        .frame(width: size * 1.06, height: size * 1.06)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(subtitle)")
    }
}
