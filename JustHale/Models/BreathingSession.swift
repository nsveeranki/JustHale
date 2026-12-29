import Foundation

enum SessionKind: String, Codable, Sendable {
    case guided
    case manual
}

struct BreathSample: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let phase: BreathingPhase
    let durationSeconds: Double
    let recordedAt: Date

    init(
        id: UUID = UUID(),
        phase: BreathingPhase,
        durationSeconds: Double,
        recordedAt: Date = Date()
    ) {
        self.id = id
        self.phase = phase
        self.durationSeconds = durationSeconds
        self.recordedAt = recordedAt
    }
}

struct BreathingSession: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let kind: SessionKind
    let exerciseName: String
    let date: Date
    let totalDurationSeconds: Double
    let breathCount: Int
    let averageInhaleSeconds: Double
    let averageExhaleSeconds: Double

    init(
        id: UUID = UUID(),
        kind: SessionKind,
        exerciseName: String,
        date: Date = Date(),
        totalDurationSeconds: Double,
        breathCount: Int,
        averageInhaleSeconds: Double,
        averageExhaleSeconds: Double
    ) {
        self.id = id
        self.kind = kind
        self.exerciseName = exerciseName
        self.date = date
        self.totalDurationSeconds = totalDurationSeconds
        self.breathCount = breathCount
        self.averageInhaleSeconds = averageInhaleSeconds
        self.averageExhaleSeconds = averageExhaleSeconds
    }

    var exhaleToInhaleRatio: Double? {
        guard averageInhaleSeconds > 0, averageExhaleSeconds > 0 else { return nil }
        return averageExhaleSeconds / averageInhaleSeconds
    }

    var formattedDuration: String {
        let total = Int(totalDurationSeconds.rounded())
        let minutes = total / 60
        let seconds = total % 60
        if minutes == 0 {
            return "\(seconds)s"
        }
        return String(format: "%d:%02d", minutes, seconds)
    }
}
