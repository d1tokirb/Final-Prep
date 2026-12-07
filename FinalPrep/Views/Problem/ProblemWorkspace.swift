import PencilKit
import SwiftUI

/// Split view for one problem: the review sheet on the left and a large canvas on the right.
struct ProblemWorkspace: View {
    @Environment(StudyStore.self) private var store
    let ref: Attempt.Ref

    @State private var showSheetPane = true
    @State private var showKey = false
    @State private var showNotes = true
    @State private var shareFile: ShareFile?
    @State private var exportError: String?
    @State private var initialDrawing: PKDrawing?

    private var problem: ProblemRef { ProblemRef(ref.problem) }
    private var attempt: Attempt { store.attempt(ref) }

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width > 900
            HStack(spacing: 0) {
                if showSheetPane {
                    PDFPane(fileName: PDFMap.reviewFile, spot: PDFMap.reviewSpot(for: ref.problem))
                        .frame(width: proxy.size.width * (wide ? 0.42 : 0.38))
                        .transition(.move(edge: .leading))
                    Divider()
                }
                workColumn
            }
        }
        .background(Theme.backdrop)
        .navigationTitle(problem.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarItems }
        .sheet(isPresented: $showKey) {
            AnswerKeySheet(problem: ref.problem)
        }
        .sheet(item: $shareFile) { file in
            ShareSheet(items: [file.url])
        }
        .alert("Could not export", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(exportError ?? "")
        }
        .onAppear {
            if initialDrawing == nil { initialDrawing = store.drawing(for: ref.id) }
        }
    }

    // MARK: Work column

    private var workColumn: some View {
        VStack(spacing: 0) {
            controlBar
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Theme.surface)
            Divider()
            if showNotes, hasNotes {
                ViewThatFits(in: .vertical) {
                    VStack(spacing: 8) { notes }
                        .padding(12)
                    ScrollView {
                        VStack(spacing: 8) { notes }
                            .padding(12)
                    }
                }
                .frame(maxHeight: 220)
                Divider()
            }
            if let initialDrawing {
                CanvasView(initialDrawing: initialDrawing, pencilOnly: store.pencilOnly) { drawing in
                    store.saveDrawing(drawing, for: ref)
                }
                .id(store.resetToken)
            } else {
                Color.white
            }
        }
    }

    private var controlBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                ProblemBadge(key: ref.problem, size: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Schedule.day(ref.dayID)?.shortTitle ?? "") · \(ref.section.title)").eyebrowStyle()
                    if let topic = ProblemCatalog.topic(for: ref.problem) {
                        Text(topic).font(.subheadline.weight(.medium))
                    }
                }
                Spacer(minLength: 8)
                gateButtons
            }
            HStack(alignment: .center, spacing: 12) {
                StatusPicker(selection: attempt.status, compact: true) { store.setStatus($0, for: ref) }
                Spacer(minLength: 0)
            }
            if !problem.checklistParts.isEmpty {
                PartsChecklist(parts: problem.checklistParts, done: attempt.partsDone) { part in
                    store.togglePart(part, for: ref)
                }
            }
        }
    }

    /// Full labels when there is room, icons in narrow portrait layouts.
    private var gateButtons: some View {
        ViewThatFits(in: .horizontal) {
            gateButtonRow.labelStyle(.titleAndIcon)
            gateButtonRow.labelStyle(.iconOnly)
        }
    }

    @ViewBuilder
    private var gateButtonRow: some View {
        HStack(spacing: 8) {
            if attempt.doneAttempting {
                Button {
                    showKey = true
                } label: {
                    Label("Check against key", systemImage: "key.fill")
                        .frame(minWidth: 44, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button {
                    store.updateAttempt(ref) { $0.doneAttempting = true }
                } label: {
                    Label("Done attempting", systemImage: "hand.raised.fill")
                        .frame(minWidth: 44, minHeight: 40)
                }
                .buttonStyle(.borderedProminent)

                Button {} label: {
                    Label("Check against key", systemImage: "lock.fill")
                        .frame(minWidth: 44, minHeight: 40)
                }
                .buttonStyle(.bordered)
                .disabled(true)
                .accessibilityHint("Available after you tap Done attempting")
            }
        }
        .fixedSize()
    }

    // MARK: Notes

    @ViewBuilder
    private var notes: some View {
        if ref.section == .cold || ref.section == .mock {
            Banner(title: "No notes", message: Reference.coldRule, symbol: "hand.raised", tint: Theme.accent)
        }
        ForEach(Reference.traps(for: ref.problem)) { trap in
            Banner(title: "Point trap · \(trap.label)", message: "\(trap.trap). \(trap.fix).",
                   symbol: "exclamationmark.triangle.fill", tint: Theme.color(.wrong))
        }
        if problem.isCalculator {
            Banner(title: "Calculator problem",
                   message: Reference.calculatorTips.joined(separator: " "),
                   symbol: "function", tint: Theme.color(.shaky))
            if attempt.doneAttempting, let calc = Reference.calculatorProblems.first(where: { $0.number == problem.number }) {
                RetryNote(idea: calc.retryIdea, done: attempt.retryWithNewNumbersDone) {
                    store.updateAttempt(ref) { $0.retryWithNewNumbersDone.toggle() }
                }
            }
        }
        if problem.isSketch {
            Banner(title: "Sketch checklist",
                   message: "\(Reference.sketchRule) \(Reference.sketchChecklist.joined(separator: " · ")).",
                   symbol: "chart.xyaxis.line", tint: Theme.accent)
        }
    }

    private var hasNotes: Bool {
        ref.section == .cold || ref.section == .mock || !Reference.traps(for: ref.problem).isEmpty
            || problem.isCalculator || problem.isSketch
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) { showSheetPane.toggle() }
            } label: {
                Label(showSheetPane ? "Hide review sheet" : "Show review sheet",
                      systemImage: showSheetPane ? "rectangle.lefthalf.inset.filled" : "rectangle")
            }
            if hasNotes {
                Button {
                    withAnimation { showNotes.toggle() }
                } label: {
                    Label(showNotes ? "Hide notes" : "Show notes",
                          systemImage: showNotes ? "text.badge.minus" : "text.badge.plus")
                }
            }
            Button {
                do {
                    shareFile = ShareFile(url: try Exporter.problemPNG(ref: ref, store: store))
                } catch {
                    exportError = error.localizedDescription
                }
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }
    }
}

struct PartsChecklist: View {
    let parts: [String]
    let done: [String]
    let toggle: (String) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Text("Parts").eyebrowStyle()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(parts, id: \.self) { part in
                        let isOn = done.contains(part)
                        Button {
                            toggle(part)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: isOn ? "checkmark" : "circle")
                                    .font(.caption.weight(.bold))
                                Text(part).font(.subheadline.weight(.semibold))
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .foregroundStyle(isOn ? Color.white : Color.primary)
                            .background(isOn ? Theme.accent : Color.clear, in: Capsule())
                            .overlay(Capsule().strokeBorder(isOn ? Theme.accent : Theme.rule, lineWidth: 1))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Part \(part)")
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
            }
            Text("\(done.filter { parts.contains($0) }.count)/\(parts.count)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Theme.mutedInk)
        }
    }
}

struct RetryNote: View {
    let idea: String
    let done: Bool
    let toggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.color(.shaky))
            VStack(alignment: .leading, spacing: 4) {
                Text("Retry with new numbers").font(.subheadline.weight(.bold))
                Text("Redo all three calculator problems with different numbers, such as a 3% rate or 5 years. \(idea).")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                Button(done ? "Retried ✓" : "Mark retried", action: toggle)
                    .buttonStyle(.bordered)
                    .tint(Theme.color(.shaky))
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.color(.shaky).opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
    }
}

/// The matching answer-key page, opened only after Done attempting.
struct AnswerKeySheet: View {
    @Environment(\.dismiss) private var dismiss
    let problem: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !PDFMap.hasAnswer(for: problem) {
                    Banner(title: "Not in the answer key",
                           message: "The key stops at problem 50, so there is no printed answer for \(problem). Check it by plugging values back in, or ask the professor.",
                           symbol: "questionmark.circle", tint: Theme.color(.shaky))
                        .padding()
                }
                PDFPane(fileName: PDFMap.answersFile, spot: PDFMap.answerSpot(for: problem))
            }
            .navigationTitle("Answer key · \(problem)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
