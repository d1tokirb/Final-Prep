import PencilKit
import SwiftUI

/// Mark each item Right, Shaky or Wrong after checking the key.
struct TriagePanel: View {
    @Environment(StudyStore.self) private var store
    let refs: [Attempt.Ref]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Banner(title: "Triage rule", message: Reference.triageRule, symbol: "checklist", tint: Theme.accent)
            VStack(alignment: .leading, spacing: 10) {
                Text("Today").eyebrowStyle()
                StatusCountsView(counts: store.statusCounts(for: refs))
            }
            HStack(spacing: 16) {
                ForEach(ProblemStatus.allCases) { status in
                    HStack(spacing: 6) {
                        Circle().fill(Theme.color(status)).frame(width: 8, height: 8)
                        Text("\(status.title): \(status.detail.lowercased())")
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.mutedInk)
                }
            }
            if refs.isEmpty {
                Text("No problems on this day yet.")
                    .foregroundStyle(Theme.mutedInk)
                    .sheetSurface(padding: 16)
            } else {
                RowGroup(items: refs) { ref in
                    TriageRow(ref: ref)
                }
            }
        }
    }
}

private struct TriageRow: View {
    @Environment(StudyStore.self) private var store
    let ref: Attempt.Ref

    var body: some View {
        let attempt = store.attempt(ref)
        HStack(spacing: 14) {
            NavigationLink(value: ref) {
                HStack(spacing: 12) {
                    ProblemBadge(key: ref.problem, size: 17)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ref.section.title).eyebrowStyle()
                        Text(attempt.doneAttempting ? "Checked against key" : "Not attempted yet")
                            .font(.caption)
                            .foregroundStyle(attempt.doneAttempting ? Theme.mutedInk : Theme.color(.shaky))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 8)
            StatusPicker(selection: attempt.status, compact: true) { store.setStatus($0, for: ref) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 64)
    }
}

/// An error-log form for every Wrong item.
struct ErrorLogPanel: View {
    @Environment(StudyStore.self) private var store
    let dayID: String
    let refs: [Attempt.Ref]

    var body: some View {
        let wrong = refs.filter { store.attempt($0).status == .wrong }
        VStack(alignment: .leading, spacing: 20) {
            PanelHeader(title: "Error log",
                        subtitle: "For every Wrong problem: what you did, and the rule that fixes it.")
            if wrong.isEmpty {
                ContentUnavailableView("No Wrong problems",
                                       systemImage: "checkmark.circle",
                                       description: Text("Mark problems in Triage. Each Wrong one gets a form here."))
                    .sheetSurface()
            } else {
                ForEach(wrong) { ref in
                    ErrorEntryEditor(ref: ref,
                                     existing: store.errorEntry(forAttempt: ref.id))
                        .id(ref.id)
                }
            }
        }
    }
}

struct ErrorEntryEditor: View {
    @Environment(StudyStore.self) private var store
    let ref: Attempt.Ref
    @State private var entry: ErrorLogEntry
    @State private var showSketch: Bool
    @State private var sketch: PKDrawing?

    init(ref: Attempt.Ref, existing: ErrorLogEntry?) {
        self.ref = ref
        let value = existing ?? ErrorLogEntry(dayID: ref.dayID, attemptID: ref.id, problem: ref.problem)
        _entry = State(initialValue: value)
        _showSketch = State(initialValue: value.hasSketch)
    }

    private var isSaved: Bool { store.errorEntry(forAttempt: entry.attemptID) != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ProblemBadge(key: ref.problem, size: 18)
                Text(ref.section.title).eyebrowStyle()
                Spacer()
                if entry.isFilled && isSaved {
                    Label("Saved", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.color(.right))
                } else {
                    Text("Fill in both fields").font(.subheadline).foregroundStyle(Theme.mutedInk)
                }
            }
            field("What I did", text: $entry.whatIDid, prompt: "e.g. Divided both sides by x and lost x = 0")
            field("The rule that fixes it", text: $entry.fixRule, prompt: "e.g. Move everything to one side and factor")

            Toggle(isOn: $showSketch.animation()) {
                Label("Pencil sketch (optional)", systemImage: "pencil.tip")
                    .font(.subheadline.weight(.medium))
            }
            .frame(minHeight: 44)
            if showSketch {
                Group {
                    if let sketch {
                        CanvasView(initialDrawing: sketch, pencilOnly: store.pencilOnly, minimumHeight: 600) { drawing in
                            entry.hasSketch = !drawing.strokes.isEmpty
                            store.saveErrorEntry(entry)
                            store.saveSketch(drawing, for: entry.id)
                        }
                    } else {
                        Color.white
                    }
                }
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.rule, lineWidth: 1))
                .onAppear {
                    if sketch == nil { sketch = store.drawing(for: StudyStore.sketchKey(entry.id)) }
                }
            }
        }
        .sheetSurface()
        .onChange(of: entry) { _, newValue in
            let hasText = !newValue.whatIDid.isEmpty || !newValue.fixRule.isEmpty
            if hasText || isSaved { store.saveErrorEntry(newValue) }
        }
    }

    private func field(_ title: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).eyebrowStyle()
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(2...6)
                .font(.body)
                .padding(12)
                .background(Theme.backdrop, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

/// Read-only list of error-log entries, used by the reminder and exam-day skim.
struct ErrorLogList: View {
    let entries: [ErrorLogEntry]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if entries.isEmpty {
                    ContentUnavailableView("Error log is empty", systemImage: "book.pages",
                                           description: Text("Entries appear here after the Error log phase."))
                }
                ForEach(entries) { entry in
                    ErrorEntryCard(entry: entry)
                }
            }
            .padding(24)
        }
        .background(Theme.backdrop)
    }
}

struct ErrorEntryCard: View {
    @Environment(StudyStore.self) private var store
    let entry: ErrorLogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ProblemBadge(key: entry.problem, size: 17)
                Text(Schedule.day(entry.dayID)?.shortTitle ?? entry.dayID).eyebrowStyle()
                Spacer()
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("What I did").eyebrowStyle()
                Text(entry.whatIDid.isEmpty ? "—" : entry.whatIDid)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("The rule that fixes it").eyebrowStyle()
                Text(entry.fixRule.isEmpty ? "—" : entry.fixRule)
                    .font(.body.weight(.semibold))
            }
            if entry.hasSketch {
                SketchThumbnail(key: StudyStore.sketchKey(entry.id))
            }
        }
        .sheetSurface(padding: 16)
    }
}

struct SketchThumbnail: View {
    @Environment(StudyStore.self) private var store
    let key: String
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 180, alignment: .leading)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.rule, lineWidth: 1))
            }
        }
        .task(id: key) {
            let drawing = store.drawing(for: key)
            guard !drawing.strokes.isEmpty else { return }
            let rect = Exporter.contentRect(of: drawing, minWidth: 300, minHeight: 120)
            image = Exporter.image(of: drawing, in: rect)
        }
    }
}
