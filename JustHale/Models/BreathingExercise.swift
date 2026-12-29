import Foundation

struct BreathingExercise: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var name: String
    var subtitle: String
    var inhaleSeconds: Double
    var holdInSeconds: Double
    var exhaleSeconds: Double
    var holdOutSeconds: Double
    var defaultCycles: Int
    var systemImage: String
    var isCustom: Bool

    init(
        id: UUID = UUID(),
        name: String,
        subtitle: String,
        inhaleSeconds: Double,
        holdInSeconds: Double,
        exhaleSeconds: Double,
        holdOutSeconds: Double,
        defaultCycles: Int = 6,
        systemImage: String = "wind",
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.inhaleSeconds = max(1, inhaleSeconds)
        self.holdInSeconds = max(0, holdInSeconds)
        self.exhaleSeconds = max(1, exhaleSeconds)
        self.holdOutSeconds = max(0, holdOutSeconds)
        self.defaultCycles = max(1, defaultCycles)
        self.systemImage = systemImage
        self.isCustom = isCustom
    }

    var activePhases: [(phase: BreathingPhase, duration: Double)] {
        let all: [(BreathingPhase, Double)] = [
            (.inhale, inhaleSeconds),
            (.holdIn, holdInSeconds),
            (.exhale, exhaleSeconds),
            (.holdOut, holdOutSeconds)
        ]
        return all.filter { $0.1 > 0 }
    }

    var cycleDuration: Double {
        inhaleSeconds + holdInSeconds + exhaleSeconds + holdOutSeconds
    }

    var patternLabel: String {
        [inhaleSeconds, holdInSeconds, exhaleSeconds, holdOutSeconds]
            .map { Self.formatSeconds($0) }
            .joined(separator: " · ")
    }

    func estimatedDuration(for cycles: Int) -> TimeInterval {
        cycleDuration * Double(max(1, cycles))
    }

    static func formatSeconds(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }

    static let builtIn: [BreathingExercise] = [
        BreathingExercise(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            name: "Box Breathing",
            subtitle: "Steady focus & nervous system reset",
            inhaleSeconds: 4,
            holdInSeconds: 4,
            exhaleSeconds: 4,
            holdOutSeconds: 4,
            defaultCycles: 6,
            systemImage: "square"
        ),
        BreathingExercise(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            name: "4-7-8 Relax",
            subtitle: "Deep calm to ease stress or prepare for sleep",
            inhaleSeconds: 4,
            holdInSeconds: 7,
            exhaleSeconds: 8,
            holdOutSeconds: 0,
            defaultCycles: 4,
            systemImage: "moon.stars"
        ),
        BreathingExercise(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
            name: "Coherent Breath",
            subtitle: "Equal inhale and exhale for gentle balance",
            inhaleSeconds: 5,
            holdInSeconds: 0,
            exhaleSeconds: 5,
            holdOutSeconds: 0,
            defaultCycles: 12,
            systemImage: "waveform.path"
        ),
        BreathingExercise(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
            name: "Long Exhale",
            subtitle: "Quick tension relief with an extended exhale",
            inhaleSeconds: 3,
            holdInSeconds: 1,
            exhaleSeconds: 6,
            holdOutSeconds: 0,
            defaultCycles: 8,
            systemImage: "wind"
        ),
        BreathingExercise(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000005")!,
            name: "Energizing Breath",
            subtitle: "Crisp inhale and short release to wake up",
            inhaleSeconds: 4,
            holdInSeconds: 0,
            exhaleSeconds: 2,
            holdOutSeconds: 0,
            defaultCycles: 10,
            systemImage: "sun.max"
        )
    ]
}
