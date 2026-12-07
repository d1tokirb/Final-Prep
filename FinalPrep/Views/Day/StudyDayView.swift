import SwiftUI

/// A regular study day: four phases in order, each with its own timer.
struct StudyDayView: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay
    @State private var selected: StudyPhase?

    private var phase: StudyPhase { selected ?? firstOpenPhase }

    private var firstOpenPhase: StudyPhase {
        StudyPhase.allCases.first { !store.isComplete($0.rawValue, on: day.id) } ?? .errorLog
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DayHeader(day: day)
                ErrorLogReminder(day: day)
                PhaseStepper(dayID: day.id, phases: StudyPhase.allCases.map { StepInfo($0) }, selected: phase.rawValue) { raw in
                    if let next = StudyPhase(rawValue: raw) {
                        withAnimation(.easeInOut(duration: 0.2)) { selected = next }
                    }
                }
                Group {
                    switch phase {
                    case .warmUp: WarmUpPhase(day: day)
                    case .coldAttempt: ColdAttemptPhase(day: day)
                    case .triage: TriagePhase(day: day)
                    case .errorLog: ErrorLogPhase(day: day)
                    }
                }
                .transition(.opacity)
                // Capture the phase on screen now: marking it done changes `firstOpenPhase`
                // before `advance` runs, which would otherwise skip a phase.
                let current = phase
                PhaseCompletionBar(dayID: day.id, key: current.rawValue, title: current.title,
                                   isLast: current == .errorLog,
                                   dayComplete: store.progress(for: day) >= 1) {
                    if let index = StudyPhase.allCases.firstIndex(of: current), index + 1 < StudyPhase.allCases.count {
                        withAnimation(.easeInOut(duration: 0.2)) { selected = StudyPhase.allCases[index + 1] }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 1040)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.backdrop)
        .navigationTitle(day.shortTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Stepper

struct StepInfo: Identifiable {
    let id: String
    let title: String
    let symbol: String

    init(_ phase: StudyPhase) { id = phase.rawValue; title = phase.title; symbol = phase.symbol }
    init(_ step: MockStep) { id = step.rawValue; title = step.title; symbol = step.symbol }
}

/// Numbered steps. A step unlocks when the one before it is done; done steps stay open so you can jump back.
struct PhaseStepper: View {
    @Environment(StudyStore.self) private var store
    let dayID: String
    let phases: [StepInfo]
    let selected: String
    let select: (String) -> Void

    var body: some View {
        // Full titles when they fit; on narrow widths (iPad mini, sidebar open) only the
        // selected step keeps its title and the others collapse to their circles.
        ViewThatFits(in: .horizontal) {
            steps(compact: false)
            steps(compact: true)
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func steps(compact: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(phases.enumerated()), id: \.element.id) { index, step in
                let done = store.isComplete(step.id, on: dayID)
                let unlocked = index == 0 || done || store.isComplete(phases[index - 1].id, on: dayID)
                let isSelected = step.id == selected
                let showTitle = !compact || isSelected
                Button {
                    select(step.id)
                } label: {
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(done ? Theme.accent : (isSelected ? Theme.accent.opacity(0.12) : Color.clear))
                            Circle()
                                .strokeBorder(done || isSelected ? Theme.accent : Theme.rule, lineWidth: 1.5)
                            if done {
                                Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                            } else if !unlocked {
                                Image(systemName: "lock.fill").font(.caption2).foregroundStyle(Theme.mutedInk)
                            } else {
                                Text("\(index + 1)").font(.subheadline.weight(.bold))
                                    .foregroundStyle(isSelected ? Theme.accent : .primary)
                            }
                        }
                        .frame(width: 30, height: 30)
                        if showTitle {
                            Text(step.title)
                                .font(.subheadline.weight(isSelected ? .bold : .medium))
                                .foregroundStyle(unlocked ? Color.primary : Theme.mutedInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: showTitle ? .infinity : nil, minHeight: 56)
                    .background(alignment: .bottom) {
                        Rectangle()
                            .fill(isSelected ? Theme.accent : Color.clear)
                            .frame(height: 3)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!unlocked)
                .accessibilityLabel("Step \(index + 1), \(step.title)\(done ? ", done" : unlocked ? "" : ", locked")")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// Marks the current phase done (unlocking the next) or reopens it.
struct PhaseCompletionBar: View {
    @Environment(StudyStore.self) private var store
    let dayID: String
    let key: String
    let title: String
    let isLast: Bool
    let dayComplete: Bool
    let advance: () -> Void

    var body: some View {
        let done = store.isComplete(key, on: dayID)
        VStack(spacing: 12) {
            if done && isLast && dayComplete {
                Banner(title: "Day complete", message: "All phases are done. Share the day for critique from the header if you want feedback.",
                       symbol: "checkmark.seal.fill", tint: Theme.color(.right))
            }
            HStack {
                if done {
                    Label("\(title) done", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.color(.right))
                    Spacer()
                    Button("Reopen") { store.setComplete(key, on: dayID, false) }
                        .buttonStyle(.bordered)
                    if !isLast {
                        Button("Next phase", action: advance)
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    Spacer()
                    Button {
                        store.setComplete(key, on: dayID, true)
                        advance()
                    } label: {
                        Label("Mark \(title.lowercased()) done", systemImage: "checkmark")
                            .font(.headline)
                            .frame(minWidth: 240, minHeight: Theme.minTap + 4)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(.top, 8)
    }
}

// MARK: - Phases

struct WarmUpPhase: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        let warm = day.warmUp.map { Attempt.Ref(dayID: day.id, section: .warmUp, problem: $0) }
        let redo = store.redoQueue(for: day).map { Attempt.Ref(dayID: day.id, section: .redo, problem: $0) }
        VStack(alignment: .leading, spacing: 20) {
            PhaseTimerView(dayID: day.id, key: StudyPhase.warmUp.rawValue,
                           minutes: Schedule.defaultPhaseMinutes(.warmUp), label: "Warm-up")
            Banner(title: "Today's warm-up", message: day.warmUpNote, symbol: "flame", tint: Theme.accent)

            if !warm.isEmpty {
                PanelHeader(title: "Warm-up problems", subtitle: "Each part has its own canvas and status.")
                RowGroup(items: warm) { ProblemRow(ref: $0) }
            }

            PanelHeader(title: "Redo queue", subtitle: redoSubtitle)
            if redo.isEmpty {
                Text(day.redo.fromDays.isEmpty
                     ? "The redo queue starts tomorrow."
                     : "Nothing to redo. No Wrong or Shaky marks from the days this queue draws on.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.mutedInk)
                    .sheetSurface(padding: 16)
            } else {
                RowGroup(items: redo) { ProblemRow(ref: $0) }
            }

            ToolkitQuizCard(dayID: day.id)
        }
    }

    private var redoSubtitle: String {
        let names = day.redo.fromDays.compactMap { Schedule.day($0)?.weekday }
        guard !names.isEmpty else { return "Misses from earlier days come back here." }
        var text = "Wrong or Shaky from \(names.joined(separator: ", "))"
        if day.redo.includeOutstanding { text += ", plus anything still not Right" }
        return text + "."
    }
}

struct ColdAttemptPhase: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        let minutes = store.dayState(day.id).coldMinutes
        let refs = day.review.map { Attempt.Ref(dayID: day.id, section: .cold, problem: $0) }
        VStack(alignment: .leading, spacing: 20) {
            PhaseTimerView(dayID: day.id, key: StudyPhase.coldAttempt.rawValue, minutes: minutes, label: "Cold attempt")
            Stepper(value: Binding(get: { minutes },
                                   set: { value in store.updateDay(day.id) { $0.coldMinutes = value } }),
                    in: 50...70, step: 5) {
                Text("Session length: \(minutes) min").font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 4)

            Banner(title: "The rule", message: "\(Reference.coldRule) Tap Done attempting before you check the key.",
                   symbol: "hand.raised.fill", tint: Theme.accent)
            if day.review.contains(where: { ProblemRef($0).isCalculator }) {
                Banner(title: "Calculator problems: 44, 45, 46",
                       message: Reference.calculatorTips.joined(separator: " "),
                       symbol: "function", tint: Theme.color(.shaky))
            }
            PanelHeader(title: "Review problems", subtitle: "\(refs.count) problems · \(day.focus)")
            RowGroup(items: refs) { ProblemRow(ref: $0) }
        }
    }
}

struct TriagePhase: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            PhaseTimerView(dayID: day.id, key: StudyPhase.triage.rawValue,
                           minutes: Schedule.defaultPhaseMinutes(.triage), label: "Triage")
            TriagePanel(refs: store.items(for: day))
        }
    }
}

struct ErrorLogPhase: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            PhaseTimerView(dayID: day.id, key: StudyPhase.errorLog.rawValue,
                           minutes: Schedule.defaultPhaseMinutes(.errorLog), label: "Error log")
            ErrorLogPanel(dayID: day.id, refs: store.items(for: day))
        }
    }
}
