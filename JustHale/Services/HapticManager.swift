import Foundation
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class HapticManager {
    static let shared = HapticManager()

    var isEnabled = true

    private init() {}

    func playPhaseCue(for phase: BreathingPhase) {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let style: UIImpactFeedbackGenerator.FeedbackStyle = switch phase {
        case .inhale: .medium
        case .holdIn: .soft
        case .exhale: .light
        case .holdOut: .rigid
        }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: 0.7)
        #endif
    }

    func playCompletion() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
        #endif
    }
}
