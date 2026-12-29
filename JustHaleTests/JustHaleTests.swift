import XCTest
@testable import JustHale

@MainActor
final class JustHaleTests: XCTestCase {
    func testBuiltInExercisesSkipZeroDurationHolds() {
        let relax = BreathingExercise.builtIn[1] // 4-7-8-0
        XCTAssertEqual(relax.activePhases.map(\.phase), [.inhale, .holdIn, .exhale])
        XCTAssertEqual(relax.cycleDuration, 19)

        let coherent = BreathingExercise.builtIn[2] // 5-0-5-0
        XCTAssertEqual(coherent.activePhases.map(\.phase), [.inhale, .exhale])
        XCTAssertEqual(coherent.cycleDuration, 10)
    }

    func testBreathingEngineAdvancesThroughPhasesAndCompletes() {
        let exercise = BreathingExercise(
            name: "Test Breath",
            subtitle: "Fast cycle",
            inhaleSeconds: 2,
            holdInSeconds: 0,
            exhaleSeconds: 3,
            holdOutSeconds: 0,
            defaultCycles: 2
        )

        let engine = BreathingEngine()
        var recordedPhases: [BreathingPhase] = []
        var completedSession: BreathingSession?

        engine.onPhaseChange = { recordedPhases.append($0) }
        engine.onComplete = { completedSession = $0 }

        engine.start(exercise: exercise, cycles: 2)
        XCTAssertEqual(engine.state, .running)
        XCTAssertEqual(engine.currentPhase, .inhale)

        engine.advance(by: 2.0)
        XCTAssertEqual(engine.currentPhase, .exhale)
        XCTAssertEqual(engine.completedBreaths, 0)

        engine.advance(by: 3.0)
        XCTAssertEqual(engine.currentCycle, 2)
        XCTAssertEqual(engine.currentPhase, .inhale)
        XCTAssertEqual(engine.completedBreaths, 1)

        engine.advance(by: 5.0)
        XCTAssertEqual(engine.state, .completed)
        XCTAssertEqual(engine.completedBreaths, 2)
        XCTAssertEqual(recordedPhases, [.inhale, .exhale, .inhale, .exhale])
        XCTAssertEqual(completedSession?.breathCount, 2)
        XCTAssertEqual(completedSession?.totalDurationSeconds ?? 0, 10, accuracy: 0.001)
    }

    func testBreathTrackerRecordsManualInhaleAndExhale() {
        let tracker = BreathTrackerEngine()
        let base = Date(timeIntervalSince1970: 1_000)

        tracker.beginInhale(at: base)
        tracker.beginExhale(at: base.addingTimeInterval(4.0))
        tracker.beginInhale(at: base.addingTimeInterval(10.0))
        let session = tracker.finishTracking(at: base.addingTimeInterval(14.0))

        XCTAssertNotNil(session)
        XCTAssertEqual(session?.kind, .manual)
        XCTAssertEqual(session?.breathCount, 1)
        XCTAssertEqual(session?.averageInhaleSeconds ?? 0, 4.0, accuracy: 0.01)
        XCTAssertEqual(session?.averageExhaleSeconds ?? 0, 6.0, accuracy: 0.01)
    }

    func testBreathingStorePersistenceAndStreak() {
        let suiteName = "com.justhale.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return XCTFail("Failed to create isolated UserDefaults")
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let calendar = Calendar.current
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        let store = BreathingStore(defaults: defaults)
        store.addSession(
            BreathingSession(
                kind: .guided,
                exerciseName: "Box Breathing",
                date: today,
                totalDurationSeconds: 120,
                breathCount: 8,
                averageInhaleSeconds: 4,
                averageExhaleSeconds: 4
            )
        )
        store.addSession(
            BreathingSession(
                kind: .manual,
                exerciseName: "Free Breath Track",
                date: yesterday,
                totalDurationSeconds: 60,
                breathCount: 6,
                averageInhaleSeconds: 4,
                averageExhaleSeconds: 6
            )
        )

        XCTAssertEqual(store.totalBreaths, 14)
        XCTAssertEqual(store.totalMinutes, 3.0, accuracy: 0.001)
        XCTAssertEqual(store.currentStreak(now: today, calendar: calendar), 2)
        XCTAssertEqual(store.lastSevenDays(now: today, calendar: calendar).count, 7)

        let reloaded = BreathingStore(defaults: defaults)
        XCTAssertEqual(reloaded.sessions.count, 2)
    }
}
