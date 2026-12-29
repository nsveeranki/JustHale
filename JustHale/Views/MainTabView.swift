import SwiftUI

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case breathe
    case track
    case exercises
    case history

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breathe: "Breathe"
        case .track: "Track"
        case .exercises: "Exercises"
        case .history: "History"
        }
    }

    var systemImage: String {
        switch self {
        case .breathe: "wind"
        case .track: "timer"
        case .exercises: "list.bullet.rectangle.portrait"
        case .history: "chart.bar.xaxis"
        }
    }
}

struct MainTabView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var selectedTab: AppTab = .breathe
    @State private var selectedExercise: BreathingExercise = BreathingExercise.builtIn[0]

    var body: some View {
        if horizontalSizeClass == .regular {
            splitLayout
        } else {
            tabLayout
        }
    }

    private var tabLayout: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                BreatheView(selectedExercise: $selectedExercise)
            }
            .tabItem {
                Label(AppTab.breathe.title, systemImage: AppTab.breathe.systemImage)
            }
            .tag(AppTab.breathe)

            NavigationStack {
                TrackerView()
            }
            .tabItem {
                Label(AppTab.track.title, systemImage: AppTab.track.systemImage)
            }
            .tag(AppTab.track)

            NavigationStack {
                ExercisesView { exercise in
                    selectedExercise = exercise
                    selectedTab = .breathe
                }
            }
            .tabItem {
                Label(AppTab.exercises.title, systemImage: AppTab.exercises.systemImage)
            }
            .tag(AppTab.exercises)

            NavigationStack {
                HistoryView()
            }
            .tabItem {
                Label(AppTab.history.title, systemImage: AppTab.history.systemImage)
            }
            .tag(AppTab.history)
        }
    }

    private var splitLayout: some View {
        NavigationSplitView {
            List(AppTab.allCases, selection: Binding(
                get: { selectedTab },
                set: { newValue in
                    if let newValue {
                        selectedTab = newValue
                    }
                }
            )) { tab in
                Label(tab.title, systemImage: tab.systemImage)
                    .tag(tab)
                    .padding(.vertical, 4)
            }
            .navigationTitle("JustHale")
            .listStyle(.sidebar)
        } detail: {
            NavigationStack {
                switch selectedTab {
                case .breathe:
                    BreatheView(selectedExercise: $selectedExercise)
                case .track:
                    TrackerView()
                case .exercises:
                    ExercisesView { exercise in
                        selectedExercise = exercise
                        selectedTab = .breathe
                    }
                case .history:
                    HistoryView()
                }
            }
        }
    }
}
