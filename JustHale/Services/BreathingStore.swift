import Foundation
import Observation

struct DailyMinutes: Identifiable, Sendable {
    let date: Date
    let minutes: Double

    var id: Date { date }
}

@MainActor
@Observable
final class BreathingStore {
    private let defaults: UserDefaults
    private let sessionsKey = "justhale.sessions.v1"
    private let customExercisesKey = "justhale.customExercises.v1"
    private let hapticsKey = "justhale.hapticsEnabled.v1"

    var sessions: [BreathingSession] = [] {
        didSet { persistSessions() }
    }

    var customExercises: [BreathingExercise] = [] {
        didSet { persistCustomExercises() }
    }

    var hapticsEnabled: Bool {
        didSet {
            defaults.set(hapticsEnabled, forKey: hapticsKey)
            HapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: hapticsKey) == nil {
            self.hapticsEnabled = true
        } else {
            self.hapticsEnabled = defaults.bool(forKey: hapticsKey)
        }
        HapticManager.shared.isEnabled = self.hapticsEnabled
        load()
    }

    var allExercises: [BreathingExercise] {
        BreathingExercise.builtIn + customExercises
    }

    func addSession(_ session: BreathingSession) {
        sessions.insert(session, at: 0)
    }

    func deleteSessions(at offsets: IndexSet) {
        let idsToDelete = offsets.map { sessions[$0].id }
        sessions.removeAll { idsToDelete.contains($0.id) }
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
    }

    func addCustomExercise(_ exercise: BreathingExercise) {
        var item = exercise
        item.isCustom = true
        customExercises.append(item)
    }

    func deleteCustomExercise(id: UUID) {
        customExercises.removeAll { $0.id == id }
    }

    // MARK: - Statistics

    var totalBreaths: Int {
        sessions.reduce(0) { $0 + $1.breathCount }
    }

    var totalMinutes: Double {
        sessions.reduce(0) { $0 + $1.totalDurationSeconds } / 60.0
    }

    func minutesToday(now: Date = Date(), calendar: Calendar = .current) -> Double {
        sessions
            .filter { calendar.isDate($0.date, inSameDayAs: now) }
            .reduce(0) { $0 + $1.totalDurationSeconds } / 60.0
    }

    var averageInhaleSeconds: Double {
        let valid = sessions.filter { $0.averageInhaleSeconds > 0 }
        guard !valid.isEmpty else { return 0 }
        return valid.reduce(0) { $0 + $1.averageInhaleSeconds } / Double(valid.count)
    }

    var averageExhaleSeconds: Double {
        let valid = sessions.filter { $0.averageExhaleSeconds > 0 }
        guard !valid.isEmpty else { return 0 }
        return valid.reduce(0) { $0 + $1.averageExhaleSeconds } / Double(valid.count)
    }

    func currentStreak(now: Date = Date(), calendar: Calendar = .current) -> Int {
        let uniqueDays = Set(sessions.map { calendar.startOfDay(for: $0.date) })
        guard !uniqueDays.isEmpty else { return 0 }

        var streak = 0
        var day = calendar.startOfDay(for: now)

        if !uniqueDays.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day),
                  uniqueDays.contains(yesterday) else {
                return 0
            }
            day = yesterday
        }

        while uniqueDays.contains(day) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    func lastSevenDays(now: Date = Date(), calendar: Calendar = .current) -> [DailyMinutes] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let seconds = sessions
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.totalDurationSeconds }
            return DailyMinutes(date: day, minutes: seconds / 60.0)
        }
    }

    // MARK: - Persistence

    private func load() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: sessionsKey),
           let decoded = try? decoder.decode([BreathingSession].self, from: data) {
            sessions = decoded
        }
        if let data = defaults.data(forKey: customExercisesKey),
           let decoded = try? decoder.decode([BreathingExercise].self, from: data) {
            customExercises = decoded
        }
    }

    private func persistSessions() {
        if let data = try? JSONEncoder().encode(sessions) {
            defaults.set(data, forKey: sessionsKey)
        }
    }

    private func persistCustomExercises() {
        if let data = try? JSONEncoder().encode(customExercises) {
            defaults.set(data, forKey: customExercisesKey)
        }
    }
}
