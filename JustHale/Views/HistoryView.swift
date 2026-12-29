import Charts
import SwiftUI

struct HistoryView: View {
    @Environment(BreathingStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        let dailyData = store.lastSevenDays()
        let columns = horizontalSizeClass == .regular
            ? Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)
            : Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)

        List {
            Section {
                LazyVGrid(columns: columns, spacing: 12) {
                    StatTile(
                        title: "Today",
                        value: String(format: "%.1f min", store.minutesToday()),
                        icon: "sun.max"
                    )
                    StatTile(
                        title: "Streak",
                        value: "\(store.currentStreak()) d",
                        icon: "flame"
                    )
                    StatTile(
                        title: "Total Breaths",
                        value: "\(store.totalBreaths)",
                        icon: "lungs"
                    )
                    StatTile(
                        title: "Avg In / Ex",
                        value: store.averageInhaleSeconds > 0
                            ? String(format: "%.1fs / %.1fs", store.averageInhaleSeconds, store.averageExhaleSeconds)
                            : "—",
                        icon: "arrow.up.arrow.down"
                    )
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                .listRowBackground(Color.clear)
            }

            Section("Last 7 Days (Minutes)") {
                Chart(dailyData) { item in
                    BarMark(
                        x: .value("Day", item.date, unit: .day),
                        y: .value("Minutes", item.minutes)
                    )
                    .foregroundStyle(Theme.inhale.gradient)
                    .cornerRadius(6)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                    }
                }
                .frame(height: 180)
                .padding(.vertical, 8)
            }

            Section("Sessions") {
                if store.sessions.isEmpty {
                    ContentUnavailableView(
                        "No Sessions Yet",
                        systemImage: "wind",
                        description: Text("Complete a guided exercise or track your breaths to see your history.")
                    )
                } else {
                    ForEach(store.sessions) { session in
                        HStack(spacing: 12) {
                            Image(systemName: session.kind == .guided ? "wind" : "timer")
                                .foregroundStyle(session.kind == .guided ? Theme.inhale : Theme.exhale)
                                .frame(width: 34, height: 34)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill((session.kind == .guided ? Theme.inhale : Theme.exhale).opacity(0.14))
                                )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(session.exerciseName)
                                    .font(.headline)
                                Text(sessionDetailText(for: session))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 3) {
                                Text(session.formattedDuration)
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                Text(session.date, style: .relative)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { offsets in
                        store.deleteSessions(at: offsets)
                    }
                }
            }
        }
        .navigationTitle("History")
    }

    private func sessionDetailText(for session: BreathingSession) -> String {
        let inhale = String(format: "%.1fs", session.averageInhaleSeconds)
        let exhale = String(format: "%.1fs", session.averageExhaleSeconds)
        return "\(session.breathCount) breaths · In \(inhale) / Ex \(exhale)"
    }
}
