import SwiftUI

struct ExercisesView: View {
    @Environment(BreathingStore.self) private var store
    let onSelect: (BreathingExercise) -> Void

    @State private var showCreateSheet = false

    var body: some View {
        List {
            Section("Guided Patterns") {
                ForEach(BreathingExercise.builtIn) { exercise in
                    ExerciseRow(exercise: exercise) {
                        onSelect(exercise)
                    }
                }
            }

            Section("Custom Patterns") {
                if store.customExercises.isEmpty {
                    Text("Create your own inhale, hold, and exhale rhythm.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.customExercises) { exercise in
                        ExerciseRow(exercise: exercise) {
                            onSelect(exercise)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                store.deleteCustomExercise(id: exercise.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Exercises")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showCreateSheet = true
                } label: {
                    Label("New Pattern", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateExerciseSheet { newExercise in
                store.addCustomExercise(newExercise)
                showCreateSheet = false
            }
        }
    }
}

private struct ExerciseRow: View {
    let exercise: BreathingExercise
    let onStart: () -> Void

    var body: some View {
        Button(action: onStart) {
            HStack(spacing: 14) {
                Image(systemName: exercise.systemImage)
                    .font(.title3)
                    .foregroundStyle(Theme.inhale)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Theme.inhale.opacity(0.14))
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(exercise.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Text("\(exercise.patternLabel) s  ·  \(exercise.defaultCycles) cycles")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.exhale)
                        .monospacedDigit()
                }

                Spacer()

                Image(systemName: "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.inhale)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

struct CreateExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (BreathingExercise) -> Void

    @State private var name = ""
    @State private var subtitle = "Custom breathing rhythm"
    @State private var inhale = 4.0
    @State private var holdIn = 2.0
    @State private var exhale = 6.0
    @State private var holdOut = 0.0
    @State private var defaultCycles = 6

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Pattern Name (e.g., Afternoon Reset)", text: $name)
                    TextField("Short Note", text: $subtitle)
                }

                Section("Timing (Seconds)") {
                    TimingStepperRow(title: "Inhale", value: $inhale, range: 1...15, color: Theme.inhale)
                    TimingStepperRow(title: "Hold (Full)", value: $holdIn, range: 0...15, color: Theme.holdIn)
                    TimingStepperRow(title: "Exhale", value: $exhale, range: 1...20, color: Theme.exhale)
                    TimingStepperRow(title: "Rest (Empty)", value: $holdOut, range: 0...15, color: Theme.holdOut)
                    Stepper("Default Cycles: \(defaultCycles)", value: $defaultCycles, in: 1...30)
                }

                Section("Preview") {
                    let preview = BreathingExercise(
                        name: name.isEmpty ? "Preview" : name,
                        subtitle: subtitle,
                        inhaleSeconds: inhale,
                        holdInSeconds: holdIn,
                        exhaleSeconds: exhale,
                        holdOutSeconds: holdOut,
                        defaultCycles: defaultCycles,
                        isCustom: true
                    )
                    LabeledContent("Pattern", value: "\(preview.patternLabel) s")
                    LabeledContent("Cycle Length", value: "\(BreathingExercise.formatSeconds(preview.cycleDuration))s")
                }
            }
            .navigationTitle("New Pattern")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let exercise = BreathingExercise(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            subtitle: subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? "Custom breathing rhythm"
                                : subtitle.trimmingCharacters(in: .whitespacesAndNewlines),
                            inhaleSeconds: inhale,
                            holdInSeconds: holdIn,
                            exhaleSeconds: exhale,
                            holdOutSeconds: holdOut,
                            defaultCycles: defaultCycles,
                            systemImage: "sparkles",
                            isCustom: true
                        )
                        onSave(exercise)
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

private struct TimingStepperRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let color: Color

    var body: some View {
        Stepper(value: $value, in: range, step: 0.5) {
            HStack {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                Text(title)
                Spacer()
                Text("\(BreathingExercise.formatSeconds(value))s")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}
