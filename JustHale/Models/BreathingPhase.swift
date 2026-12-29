import Foundation

enum BreathingPhase: String, Codable, CaseIterable, Sendable, Identifiable {
    case inhale
    case holdIn
    case exhale
    case holdOut

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inhale: "Inhale"
        case .holdIn: "Hold"
        case .exhale: "Exhale"
        case .holdOut: "Rest"
        }
    }

    var instruction: String {
        switch self {
        case .inhale: "Breathe in slowly through your nose"
        case .holdIn: "Keep your lungs gently full"
        case .exhale: "Release slowly through your mouth"
        case .holdOut: "Stay soft and relaxed"
        }
    }

    var systemImage: String {
        switch self {
        case .inhale: "arrow.up.circle.fill"
        case .holdIn: "pause.circle.fill"
        case .exhale: "arrow.down.circle.fill"
        case .holdOut: "circle.dotted"
        }
    }
}
