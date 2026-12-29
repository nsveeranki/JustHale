import Foundation
import Observation

@MainActor
@Observable
final class BreathTrackerEngine {
    enum ActivePhase: Equatable, Sendable {
        case idle
        case inhaling
        case exhaling
    }

    private(set) var activePhase: ActivePhase = .idle
    private(set) var currentPhaseElapsed: Double = 0
    private(set) var samples: [BreathSample] = []

    private var phaseStartDate: Date?
    private var timerTask: Task<Void, Never>?

    var inhaleSamples: [BreathSample] {
        samples.filter { $0.phase == .inhale }
    }

    var exhaleSamples: [BreathSample] {
        samples.filter { $0.phase == .exhale }
    }

    var breathCount: Int {
        min(inhaleSamples.count, exhaleSamples.count)
    }

    var averageInhale: Double {
        guard !inhaleSamples.isEmpty else { return 0 }
        return inhaleSamples.reduce(0) { $0 + $1.durationSeconds } / Double(inhaleSamples.count)
    }

    var averageExhale: Double {
        guard !exhaleSamples.isEmpty else { return 0 }
        return exhaleSamples.reduce(0) { $0 + $1.durationSeconds } / Double(exhaleSamples.count)
    }

    var totalTrackedSeconds: Double {
        samples.reduce(0) { $0 + $1.durationSeconds }
    }

    var ratioText: String {
        guard averageInhale > 0, averageExhale > 0 else { return "—" }
        return String(format: "1 : %.1f", averageExhale / averageInhale)
    }

    var orbExpansion: Double {
        switch activePhase {
        case .idle:
            return 0.25
        case .inhaling:
            return min(0.25 + (currentPhaseElapsed / 6.0) * 0.75, 1.0)
        case .exhaling:
            return max(1.0 - (currentPhaseElapsed / 7.0) * 0.85, 0.15)
        }
    }

    var displayPhase: BreathingPhase {
        switch activePhase {
        case .idle, .inhaling: .inhale
        case .exhaling: .exhale
        }
    }

    func beginInhale(at date: Date = Date()) {
        if activePhase == .inhaling { return }
        recordCurrentPhaseIfNeeded(endingAt: date)
        activePhase = .inhaling
        phaseStartDate = date
        currentPhaseElapsed = 0
        HapticManager.shared.playPhaseCue(for: .inhale)
        startTimer()
    }

    func beginExhale(at date: Date = Date()) {
        if activePhase == .exhaling { return }
        recordCurrentPhaseIfNeeded(endingAt: date)
        activePhase = .exhaling
        phaseStartDate = date
        currentPhaseElapsed = 0
        HapticManager.shared.playPhaseCue(for: .exhale)
        startTimer()
    }

    func togglePhase(at date: Date = Date()) {
        switch activePhase {
        case .idle, .exhaling:
            beginInhale(at: date)
        case .inhaling:
            beginExhale(at: date)
        }
    }

    func finishTracking(at date: Date = Date()) -> BreathingSession? {
        recordCurrentPhaseIfNeeded(endingAt: date)
        stopTimer()
        activePhase = .idle
        phaseStartDate = nil
        currentPhaseElapsed = 0

        let count = max(breathCount, samples.isEmpty ? 0 : 1)
        guard count > 0, totalTrackedSeconds >= 1.0 else {
            samples = []
            return nil
        }

        let session = BreathingSession(
            kind: .manual,
            exerciseName: "Free Breath Track",
            date: date,
            totalDurationSeconds: totalTrackedSeconds,
            breathCount: count,
            averageInhaleSeconds: averageInhale,
            averageExhaleSeconds: averageExhale
        )
        samples = []
        return session
    }

    func reset() {
        stopTimer()
        activePhase = .idle
        phaseStartDate = nil
        currentPhaseElapsed = 0
        samples = []
    }

    private func recordCurrentPhaseIfNeeded(endingAt date: Date) {
        guard let start = phaseStartDate else { return }
        let duration = date.timeIntervalSince(start)
        guard duration >= 0.4 else { return }
        let phase: BreathingPhase = switch activePhase {
        case .inhaling: .inhale
        case .exhaling: .exhale
        case .idle: .inhale
        }
        samples.append(BreathSample(phase: phase, durationSeconds: duration, recordedAt: date))
    }

    private func startTimer() {
        guard timerTask == nil else { return }
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                guard !Task.isCancelled else { break }
                guard let self, let start = self.phaseStartDate else { break }
                self.currentPhaseElapsed = max(0, Date().timeIntervalSince(start))
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }
}
