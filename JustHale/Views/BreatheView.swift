import SwiftUI

struct BreatheView: View {
    @Environment(BreathingStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Binding var selectedExercise: BreathingExercise
    @State private var engine = BreathingEngine()
    @State private var cycles: Int = 6
    @State private var showCompletionSheet = false
    @State private var lastCompletedSession: BreathingSession?

    private var activeGradientPhase: BreathingPhase? {
        engine.isActive ? engine.currentPhase : nil
    }

    var body: some View {
        ZStack {
            Theme.gradient(for: activeGradientPhase)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.8), value: activeGradientPhase)

            GeometryReader { proxy in
                let isWide = horizontalSizeClass == .regular && proxy.size.width > 680
                let orbSize = min(
                    max(isWide ? 280 : 220, min(proxy.size.width * 0.56, proxy.size.height * 0.38)),
                    340
                )

                ScrollView {
                    VStack(spacing: 24) {
                        headerSection

                        if isWide {
                            HStack(alignment: .center, spacing: 40) {
                                orbSection(size: orbSize)
                                    .frame(maxWidth: .infinity)
                                controlsSection
                                    .frame(maxWidth: 340)
                            }
                            .padding(.horizontal, 24)
                        } else {
                            orbSection(size: orbSize)
                            controlsSection
                                .padding(.horizontal)
                        }
                    }
                    .padding(.vertical, 20)
                    .frame(maxWidth: 920)
                    .frame(minHeight: proxy.size.height)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle("Breathe")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.hapticsEnabled.toggle()
                } label: {
                    Image(systemName: store.hapticsEnabled ? "waveform" : "waveform.slash")
                }
                .accessibilityLabel(store.hapticsEnabled ? "Disable haptics" : "Enable haptics")
            }
        }
        .onAppear {
            if !engine.isActive {
                cycles = selectedExercise.defaultCycles
            }
            engine.onPhaseChange = { phase in
                HapticManager.shared.playPhaseCue(for: phase)
            }
            engine.onComplete = { session in
                HapticManager.shared.playCompletion()
                store.addSession(session)
                lastCompletedSession = session
                showCompletionSheet = true
            }
        }
        .onChange(of: selectedExercise) { _, newValue in
            if engine.isActive {
                _ = engine.stopEarly()
            }
            cycles = newValue.defaultCycles
        }
        .sheet(isPresented: $showCompletionSheet, onDismiss: {
            if engine.state == .completed {
                engine.reset()
            }
        }) {
            if let session = lastCompletedSession {
                SessionSummarySheet(session: session) {
                    showCompletionSheet = false
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 6) {
            Menu {
                ForEach(store.allExercises) { exercise in
                    Button {
                        selectedExercise = exercise
                    } label: {
                        Label(
                            "\(exercise.name) (\(exercise.patternLabel))",
                            systemImage: exercise.id == selectedExercise.id ? "checkmark" : exercise.systemImage
                        )
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: selectedExercise.systemImage)
                    Text(selectedExercise.name)
                        .font(.title2.weight(.semibold))
                    if !engine.isActive {
                        Image(systemName: "chevron.down")
                            .font(.subheadline.weight(.semibold))
                    }
                }
                .foregroundStyle(.primary)
            }
            .disabled(engine.isActive)

            Text(engine.isActive ? engine.currentPhase.instruction : selectedExercise.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    private func orbSection(size: CGFloat) -> some View {
        let displayPhase: BreathingPhase = engine.isActive ? engine.currentPhase : .inhale
        let orbTitle: String = switch engine.state {
        case .idle: "Ready"
        case .running: engine.currentPhase.title
        case .paused: "Paused"
        case .completed: "Done"
        }
        let orbSubtitle: String = switch engine.state {
        case .idle: "\(selectedExercise.patternLabel) s"
        case .running, .paused: String(format: "%.1fs", engine.remainingPhaseSeconds)
        case .completed: "\(engine.completedBreaths) breaths"
        }

        return VStack(spacing: 16) {
            BreathingOrbView(
                phase: displayPhase,
                expansion: engine.orbExpansion,
                progress: engine.isActive ? engine.phaseProgress : nil,
                title: orbTitle,
                subtitle: orbSubtitle,
                size: size
            )

            if engine.isActive {
                HStack(spacing: 20) {
                    Label("Cycle \(engine.currentCycle) of \(engine.targetCycles)", systemImage: "repeat")
                    Label("\(engine.completedBreaths) breaths", systemImage: "lungs")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
        }
    }

    private var controlsSection: some View {
        VStack(spacing: 16) {
            // Phase breakdown strip
            HStack(spacing: 10) {
                ForEach(selectedExercise.activePhases, id: \.phase) { item in
                    let isCurrent = engine.isActive && engine.currentPhase == item.phase
                    VStack(spacing: 4) {
                        Text(item.phase.title)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(isCurrent ? Theme.color(for: item.phase) : .secondary)
                        Text("\(BreathingExercise.formatSeconds(item.duration))s")
                            .font(.headline.weight(.semibold))
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                isCurrent
                                    ? Theme.color(for: item.phase).opacity(0.16)
                                    : Color(.secondarySystemGroupedBackground)
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isCurrent ? Theme.color(for: item.phase) : .clear, lineWidth: 1.5)
                    )
                }
            }

            if !engine.isActive {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cycles")
                            .font(.subheadline.weight(.semibold))
                        Text("\(cycles) · \(formatDuration(selectedExercise.estimatedDuration(for: cycles)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Spacer()
                    Stepper("Cycles", value: $cycles, in: 1...30)
                        .labelsHidden()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }

            // Primary action buttons
            actionButtons
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        HStack(spacing: 12) {
            switch engine.state {
            case .idle, .completed:
                Button {
                    engine.start(exercise: selectedExercise, cycles: cycles)
                } label: {
                    Label("Start Session", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.inhale)
                .controlSize(.large)

            case .running:
                Button {
                    engine.pause()
                } label: {
                    Label("Pause", systemImage: "pause.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.color(for: engine.currentPhase))
                .controlSize(.large)

                stopButton

            case .paused:
                Button {
                    engine.resume()
                } label: {
                    Label("Resume", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.inhale)
                .controlSize(.large)

                stopButton
            }
        }
    }

    private var stopButton: some View {
        Button(role: .destructive) {
            if let session = engine.stopEarly() {
                store.addSession(session)
                lastCompletedSession = session
                showCompletionSheet = true
            }
        } label: {
            Image(systemName: "stop.fill")
                .font(.headline)
                .padding(14)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .accessibilityLabel("Stop session")
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        let min = total / 60
        let sec = total % 60
        if min == 0 { return "\(sec)s" }
        if sec == 0 { return "\(min)m" }
        return "\(min)m \(sec)s"
    }
}

struct SessionSummarySheet: View {
    let session: BreathingSession
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.exhale)

                VStack(spacing: 6) {
                    Text("Session Saved")
                        .font(.title2.weight(.bold))
                    Text(session.exerciseName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    StatTile(title: "Duration", value: session.formattedDuration, icon: "clock")
                    StatTile(title: "Breaths", value: "\(session.breathCount)", icon: "lungs")
                    StatTile(
                        title: "Avg Inhale",
                        value: String(format: "%.1fs", session.averageInhaleSeconds),
                        icon: "arrow.up.circle"
                    )
                    StatTile(
                        title: "Avg Exhale",
                        value: String(format: "%.1fs", session.averageExhaleSeconds),
                        icon: "arrow.down.circle"
                    )
                }

                Spacer()

                Button("Done", action: onDismiss)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.exhale)
                    .controlSize(.large)
            }
            .padding(24)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}
