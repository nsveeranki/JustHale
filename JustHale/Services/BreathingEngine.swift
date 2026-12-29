import Foundation
import Observation

@MainActor
@Observable
final class BreathingEngine {
    enum State: Equatable, Sendable {
        case idle
        case running
        case paused
        case completed
    }

    private(set) var state: State = .idle
    private(set) var currentExercise: BreathingExercise = BreathingExercise.builtIn[0]
    private(set) var targetCycles: Int = 6
    private(set) var currentCycle: Int = 1
    private(set) var currentPhaseIndex: Int = 0
    private(set) var phaseElapsed: Double = 0
    private(set) var totalElapsed: Double = 0
    private(set) var completedBreaths: Int = 0
    private(set) var completedSession: BreathingSession?

    var onPhaseChange: ((BreathingPhase) -> Void)?
    var onComplete: ((BreathingSession) -> Void)?

    private var timerTask: Task<Void, Never>?
    private var lastTickDate: Date?

    var activePhases: [(phase: BreathingPhase, duration: Double)] {
        currentExercise.activePhases
    }

    var currentPhase: BreathingPhase {
        guard !activePhases.isEmpty else { return .inhale }
        let safeIndex = min(currentPhaseIndex, activePhases.count - 1)
        return activePhases[safeIndex].phase
    }

    var currentPhaseDuration: Double {
        guard !activePhases.isEmpty else { return 4 }
        let safeIndex = min(currentPhaseIndex, activePhases.count - 1)
        return activePhases[safeIndex].duration
    }

    var phaseProgress: Double {
        guard currentPhaseDuration > 0 else { return 0 }
        return min(max(phaseElapsed / currentPhaseDuration, 0), 1)
    }

    var remainingPhaseSeconds: Double {
        max(0, currentPhaseDuration - phaseElapsed)
    }

    /// Normalized orb scale in [0.0, 1.0]: expands during inhale, stays full during holdIn,
    /// contracts during exhale, stays relaxed during holdOut.
    var orbExpansion: Double {
        guard state == .running || state == .paused else { return 0.25 }
        switch currentPhase {
        case .inhale:
            return smoothStep(phaseProgress)
        case .holdIn:
            return 1.0
        case .exhale:
            return 1.0 - smoothStep(phaseProgress)
        case .holdOut:
            return 0.0
        }
    }

    var isActive: Bool {
        state == .running || state == .paused
    }

    func start(exercise: BreathingExercise, cycles: Int) {
        stopTimer()
        currentExercise = exercise
        targetCycles = max(1, cycles)
        currentCycle = 1
        currentPhaseIndex = 0
        phaseElapsed = 0
        totalElapsed = 0
        completedBreaths = 0
        completedSession = nil
        state = .running
        lastTickDate = Date()
        onPhaseChange?(currentPhase)
        startTimer()
    }

    func pause() {
        guard state == .running else { return }
        state = .paused
        stopTimer()
        lastTickDate = nil
    }

    func resume() {
        guard state == .paused else { return }
        state = .running
        lastTickDate = Date()
        startTimer()
    }

    @discardableResult
    func stopEarly() -> BreathingSession? {
        stopTimer()
        lastTickDate = nil
        let session = buildSessionIfEligible()
        if let session {
            completedSession = session
        }
        state = .idle
        phaseElapsed = 0
        currentPhaseIndex = 0
        currentCycle = 1
        return session
    }

    func reset() {
        stopTimer()
        lastTickDate = nil
        state = .idle
        currentPhaseIndex = 0
        currentCycle = 1
        phaseElapsed = 0
        totalElapsed = 0
        completedBreaths = 0
        completedSession = nil
    }

    /// Advances the engine deterministically by `delta` seconds (also used by unit tests).
    func advance(by delta: Double) {
        guard state == .running, delta > 0 else { return }
        let phases = activePhases
        guard !phases.isEmpty else { return }

        var remaining = delta
        while remaining > 0 && state == .running {
            let phaseDuration = phases[currentPhaseIndex].duration
            let needed = phaseDuration - phaseElapsed

            if remaining < needed {
                phaseElapsed += remaining
                totalElapsed += remaining
                remaining = 0
            } else {
                phaseElapsed = 0
                totalElapsed += needed
                remaining -= needed

                if phases[currentPhaseIndex].phase == .exhale {
                    completedBreaths += 1
                }

                if currentPhaseIndex + 1 < phases.count {
                    currentPhaseIndex += 1
                    onPhaseChange?(phases[currentPhaseIndex].phase)
                } else if currentCycle < targetCycles {
                    currentCycle += 1
                    currentPhaseIndex = 0
                    onPhaseChange?(phases[0].phase)
                } else {
                    completeSession()
                    return
                }
            }
        }
    }

    private func completeSession() {
        stopTimer()
        lastTickDate = nil
        state = .completed
        if let session = buildSessionIfEligible() {
            completedSession = session
            onComplete?(session)
        }
    }

    private func buildSessionIfEligible() -> BreathingSession? {
        guard completedBreaths > 0 else { return nil }
        return BreathingSession(
            kind: .guided,
            exerciseName: currentExercise.name,
            totalDurationSeconds: totalElapsed,
            breathCount: completedBreaths,
            averageInhaleSeconds: currentExercise.inhaleSeconds,
            averageExhaleSeconds: currentExercise.exhaleSeconds
        )
    }

    private func startTimer() {
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                guard !Task.isCancelled else { break }
                guard let self, self.state == .running else { break }
                let now = Date()
                if let last = self.lastTickDate {
                    let delta = min(now.timeIntervalSince(last), 0.5)
                    self.advance(by: delta)
                }
                self.lastTickDate = now
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func smoothStep(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return x * x * (3 - 2 * x)
    }
}
