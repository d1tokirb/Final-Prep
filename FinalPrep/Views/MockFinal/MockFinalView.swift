import SwiftUI

/// Tue 12/15: build a mock from one part of every topic plus everything still missed, take it, then triage and log.
struct MockFinalView: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay
    @State private var selected: MockStep?

    private var step: MockStep { selected ?? firstOpenStep }

    private var firstOpenStep: MockStep {
        MockStep.allCases.first { !store.isComplete($0.rawValue, on: day.id) } ?? .nightBefore
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DayHeader(day: day)
                ErrorLogReminder(day: day)
                PhaseStepper(dayID: day.id, phases: MockStep.allCases.map { StepInfo($0) }, selected: step.rawValue) { raw in
                    if let next = MockStep(rawValue: raw) {
                        withAnimation(.easeInOut(duration: 0.2)) { selected = next }
                    }
                }
                Group {
                    switch step {
                    case .build: MockBuilder(day: day) { go(to: .exam) }
                    case .exam: MockExam(day: day)
                    case .triage:
                        VStack(alignment: .leading, spacing: 20) {
                            PhaseTimerView(dayID: day.id, key: MockStep.triage.rawValue, minutes: 5, label: "Triage")
                            TriagePanel(refs: store.items(for: day))
                        }
                    case .errorLog:
                        VStack(alignment: .leading, spacing: 20) {
                            PhaseTimerView(dayID: day.id, key: MockStep.errorLog.rawValue, minutes: 10, label: "Error log")
                            ErrorLogPanel(dayID: day.id, refs: store.items(for: day))
                        }
                    case .nightBefore: NightBeforeChecklist()
                    }
                }
                // Capture the step on screen now: marking it done changes `firstOpenStep`
                // before `advance` runs, which would otherwise skip a step.
                let current = step
                if current != .build {
                    PhaseCompletionBar(dayID: day.id, key: current.rawValue, title: current.title,
                                       isLast: current == .nightBefore,
                                       dayComplete: store.progress(for: day) >= 1) {
                        if let index = MockStep.allCases.firstIndex(of: current), index + 1 < MockStep.allCases.count {
                            go(to: MockStep.allCases[index + 1])
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 1040)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.backdrop)
        .navigationTitle("Mock final")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func go(to next: MockStep) {
        withAnimation(.easeInOut(duration: 0.2)) { selected = next }
    }
}

private struct MockBuilder: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay
    let onStart: () -> Void

    var body: some View {
        let mock = store.dayState(day.id).mock
        let plan = store.mockPlan(seed: mock.seed)
        VStack(alignment: .leading, spacing: 20) {
            if mock.hasStarted {
                Banner(title: "Mock already built",
                       message: "\(mock.items.count) items are locked in. Rebuilding picks new parts; work already done is kept.",
                       symbol: "lock.fill", tint: Theme.accent)
                HStack {
                    Button("Rebuild mock", role: .destructive) { store.rebuildMock() }
                        .buttonStyle(.bordered)
                    Spacer()
                    Button("Go to mock", action: onStart).buttonStyle(.borderedProminent)
                }
            } else {
                PanelHeader(title: "Build the mock",
                            subtitle: "One part of every topic, plus every problem still marked Wrong or Shaky. No calculator except 44 to 46, which come last.")
                HStack(spacing: 16) {
                    Stepper(value: Binding(get: { mock.minutes }, set: { store.setMockMinutes($0) }),
                            in: 30...180, step: 5) {
                        Label("Time limit: \(mock.minutes) min", systemImage: "timer")
                            .font(.headline)
                    }
                    .frame(maxWidth: 360)
                    Spacer()
                    Button {
                        withAnimation { store.reshuffleMock() }
                    } label: {
                        Label("Reshuffle parts", systemImage: "shuffle").frame(minHeight: Theme.minTap)
                    }
                    .buttonStyle(.bordered)
                }
                .sheetSurface(padding: 16)

                section(title: "One part of every topic", count: plan.topicPicks.count) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], alignment: .leading, spacing: 10) {
                        ForEach(plan.topicPicks) { pick in
                            HStack(spacing: 10) {
                                ProblemBadge(key: pick.key, size: 15)
                                Text(pick.topic).font(.subheadline)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                }
                section(title: "Still Wrong or Shaky", count: plan.stillMissed.count) {
                    if plan.stillMissed.isEmpty {
                        Text("Nothing outstanding. Every marked problem is currently Right.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.mutedInk)
                    } else {
                        FlowKeys(keys: plan.stillMissed)
                    }
                }
                section(title: "Calculator allowed, shown last", count: plan.calculator.count) {
                    FlowKeys(keys: plan.calculator)
                }

                HStack {
                    Spacer()
                    Button {
                        store.startMock()
                        onStart()
                    } label: {
                        Label("Start the \(mock.minutes)-minute mock", systemImage: "play.fill")
                            .font(.headline)
                            .frame(minWidth: 280, minHeight: Theme.minTap + 4)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }

    private func section<Content: View>(title: String, count: Int, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title).font(.headline)
                Text("\(count)").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.mutedInk)
            }
            content()
        }
        .sheetSurface(padding: 16)
    }
}

private struct FlowKeys: View {
    let keys: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(keys, id: \.self) { ProblemBadge(key: $0, size: 15) }
        }
    }
}

private struct MockExam: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        let mock = store.dayState(day.id).mock
        let refs = store.items(for: day)
        let noCalc = refs.filter { !ProblemRef($0.problem).isCalculator }
        let calc = refs.filter { ProblemRef($0.problem).isCalculator }
        VStack(alignment: .leading, spacing: 20) {
            if !mock.hasStarted {
                ContentUnavailableView("Build the mock first", systemImage: "square.stack.3d.up",
                                       description: Text("Open the Build step to pick the items and set the timer."))
                    .sheetSurface()
            } else {
                PhaseTimerView(dayID: day.id, key: MockStep.exam.rawValue, minutes: mock.minutes, label: "Mock final")
                Banner(title: "Exam conditions",
                       message: "No notes. No calculator except problems 44, 45 and 46, which are last. Tap Done attempting on each before checking the key in Triage.",
                       symbol: "hand.raised.fill", tint: Theme.accent)
                PanelHeader(title: "No calculator", subtitle: "\(noCalc.count) items")
                RowGroup(items: noCalc) { ProblemRow(ref: $0) }
                PanelHeader(title: "Calculator allowed", subtitle: "Do these last.")
                Banner(title: "Calculator tips", message: Reference.calculatorTips.joined(separator: " "),
                       symbol: "function", tint: Theme.color(.shaky))
                RowGroup(items: calc) { ProblemRow(ref: $0) }
            }
        }
    }
}

struct NightBeforeChecklist: View {
    @Environment(StudyStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PanelHeader(title: "Night before", subtitle: "Dec 15")
            VStack(spacing: 0) {
                ForEach(Reference.nightBefore) { item in
                    ChecklistRow(text: item.text, isOn: store.isChecked(item.id, on: Schedule.mockDayID)) {
                        store.toggleChecked(item.id, on: Schedule.mockDayID)
                    }
                    .padding(.horizontal, 16)
                    if item.id != Reference.nightBefore.last?.id { Divider().padding(.leading, 16) }
                }
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
        }
    }
}
