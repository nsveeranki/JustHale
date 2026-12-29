import SwiftUI

enum Theme {
    static let inhale = Color(red: 0.14, green: 0.67, blue: 0.90)
    static let holdIn = Color(red: 0.49, green: 0.52, blue: 0.95)
    static let exhale = Color(red: 0.16, green: 0.76, blue: 0.60)
    static let holdOut = Color(red: 0.62, green: 0.53, blue: 0.88)

    static let backgroundTop = Color(red: 0.05, green: 0.09, blue: 0.14)
    static let backgroundBottom = Color(red: 0.07, green: 0.15, blue: 0.20)
    static let cardLight = Color(.secondarySystemGroupedBackground)

    static func color(for phase: BreathingPhase) -> Color {
        switch phase {
        case .inhale:
            return inhale
        case .holdIn:
            return holdIn
        case .exhale:
            return exhale
        case .holdOut:
            return holdOut
        }
    }

    static func gradient(for phase: BreathingPhase?) -> LinearGradient {
        let accent = phase.map { color(for: $0) } ?? inhale
        return LinearGradient(
            colors: [
                accent.opacity(0.28),
                accent.opacity(0.08),
                Color(.systemGroupedBackground)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static func orbGradient(for phase: BreathingPhase) -> RadialGradient {
        let primary = color(for: phase)
        let secondary: Color = switch phase {
        case .inhale: Color(red: 0.07, green: 0.42, blue: 0.70)
        case .holdIn: Color(red: 0.30, green: 0.31, blue: 0.78)
        case .exhale: Color(red: 0.06, green: 0.50, blue: 0.42)
        case .holdOut: Color(red: 0.42, green: 0.32, blue: 0.68)
        }
        return RadialGradient(
            colors: [primary.opacity(0.95), secondary.opacity(0.88)],
            center: .topLeading,
            startRadius: 12,
            endRadius: 170
        )
    }
}
