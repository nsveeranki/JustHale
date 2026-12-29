import SwiftUI

struct TrackerView: View {
    @Environment(BreathingStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    enum InputMode: String, CaseIterable, Identifiable {
        case tap = "Tap to Toggle"
        case hold = "Hold to Inhale"
        var id: String { rawValue }
    }

    @State private var tracker = BreathTrackerEngine()
    @State private var inputMode: InputMode = .tap
    @State private var isPressingOrb = false
    @State private var showSummarySheet = false
    @State private var savedSession: BreathingSession?

    var body: some View {
        ZStack {
            Theme.gradient(for: tracker.activePhase == .idle ? nil : tracker.displayPhase)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.4), value: tracker.activePhase)

            GeometryReader { proxy in
                let isWide = horizontalSizeClass == .regular && proxy.size.width > 680
                let orbSize = min(
                    max(isWide ? 260 : 210, min(proxy.size.width * 0.54, proxy.size.height * 0.36)),
                    320
                )

                ScrollView {
                    VStack(spacing: 22) {
                        Picker("Input Mode", selection: $inputMode) {
                            ForEach(InputMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 420)
                        .padding(.horizontal)

                        if isWide {
                            HStack(alignment: .center, spacing: 36) {
                                trackerOrbSection(size: orbSize)
                                    .frame(maxWidth: .infinity)
                                statsAndActionsSection
                                    .frame(maxWidth: 360)
                            }
                            .padding(.horizontal, 24)
                        } else {
                            trackerOrbSection(size: orbSize)
                            statsAndActionsSection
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
        .navigationTitle("Track Breath")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showSummarySheet) {
            if let session = savedSession {
                SessionSummarySheet(session: session) {
                    showSummarySheet = false
                }
            }
        }
    }

    private func trackerOrbSection(size: CGFloat) -> some View {
        let title: String = switch tracker.activePhase {
        case .idle: inputMode == .hold ? "Hold" : "Tap"
        case .inhaling: "Inhale"
        case .exhaling: "Exhale"
        }
        let subtitle: String = tracker.activePhase == .idle
            ? (inputMode == .hold ? "Press & hold" : "Start tracking")
            : String(format: "%.1fs", tracker.currentPhaseElapsed)

        return VStack(spacing: 14) {
            BreathingOrbView(
                phase: tracker.displayPhase,
                expansion: tracker.orbExpansion,
                progress: nil,
                title: title,
                subtitle: subtitle,
                size: size
            )
            .contentShape(Circle())
            .onTapGesture {
                if inputMode == .tap {
                    tracker.togglePhase()
                }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard inputMode == .hold, !isPressingOrb else { return }
                        isPressingOrb = true
                        tracker.beginInhale()
                    }
                    .onEnded { _ in
                        guard inputMode == .hold else { return }
                        isPressingOrb = false
                        tracker.beginExhale()
                    }
            )
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(
                inputMode == .tap
                    ? "Double tap to switch between inhale and exhale"
                    : "Hold while inhaling and release while exhaling"
            )

            Text(helperCopy)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    private var helperCopy: String {
        switch (inputMode, tracker.activePhase) {
        case (.tap, .idle):
            "Tap the orb when you start inhaling, then tap again to exhale."
        case (.tap, .inhaling):
            "Tap when you switch to exhale."
        case (.tap, .exhaling):
            "Tap when you begin your next inhale."
        case (.hold, .idle):
            "Press and hold the orb while inhaling. Release as you exhale."
        case (.hold, .inhaling):
            "Keep holding gently, then release to exhale."
        case (.hold, .exhaling):
            "Press and hold again for your next inhale."
        }
    }

    private var statsAndActionsSection: some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(
                    title: "Avg Inhale",
                    value: tracker.averageInhale > 0 ? String(format: "%.1fs", tracker.averageInhale) : "—",
                    icon: "arrow.up.circle"
                )
                StatTile(
                    title: "Avg Exhale",
                    value: tracker.averageExhale > 0 ? String(format: "%.1fs", tracker.averageExhale) : "—",
                    icon: "arrow.down.circle"
                )
                StatTile(
                    title: "Breaths",
                    value: "\(tracker.breathCount)",
                    icon: "lungs"
                )
                StatTile(
                    title: "In : Ex Ratio",
                    value: tracker.ratioText,
                    icon: "scalemass"
                )
            }

            HStack(spacing: 12) {
                if inputMode == .tap {
                    Button {
                        tracker.togglePhase()
                    } label: {
                        Label(
                            tracker.activePhase == .inhaling ? "Switch to Exhale" : "Start Inhale",
                            systemImage: tracker.activePhase == .inhaling
                                ? "arrow.down.circle.fill"
                                : "arrow.up.circle.fill"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(tracker.activePhase == .inhaling ? Theme.exhale : Theme.inhale)
                }

                Button {
                    if let session = tracker.finishTracking() {
                        store.addSession(session)
                        savedSession = session
                        showSummarySheet = true
                    }
                } label: {
                    Label("Save", systemImage: "checkmark.circle")
                        .font(.headline)
                        .frame(maxWidth: inputMode == .hold ? .infinity : nil)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                .disabled(tracker.activePhase == .idle && tracker.samples.isEmpty)

                if tracker.activePhase != .idle || !tracker.samples.isEmpty {
                    Button(role: .destructive) {
                        tracker.reset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.headline)
                            .padding(12)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Reset tracker")
                }
            }

            if !tracker.samples.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recent Breaths")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    ForEach(tracker.samples.suffix(6).reversed()) { sample in
                        HStack {
                            Label(sample.phase.title, systemImage: sample.phase.systemImage)
                                .foregroundStyle(Theme.color(for: sample.phase))
                            Spacer()
                            Text(String(format: "%.1fs", sample.durationSeconds))
                                .font(.subheadline.weight(.medium))
                                .monospacedDigit()
                        }
                        .padding(.vertical, 2)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
        }
    }
}
