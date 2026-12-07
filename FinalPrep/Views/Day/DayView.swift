import SwiftUI

/// Routes a schedule day to its screen.
struct DayView: View {
    let day: StudyDay

    var body: some View {
        switch day.kind {
        case .study: StudyDayView(day: day)
        case .mock: MockFinalView(day: day)
        case .exam: ExamDayView(mode: .examDay)
        }
    }
}

struct DayHeader: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    @State private var shareFile: ShareFile?
    @State private var exportError: String?

    private var dayNumber: Int { Schedule.index(of: day.id) + 1 }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("Day \(dayNumber) of \(Schedule.studyDays.count) · \(day.shortTitle)").eyebrowStyle()
                    if day.id == store.todayID {
                        Text("Today")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .foregroundStyle(.white)
                            .background(Theme.accent, in: Capsule())
                    }
                }
                Text(day.focus)
                    .font(Theme.display(30, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
                Label(day.targetText, systemImage: "clock")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.mutedInk)
            }
            Spacer(minLength: 12)
            VStack(spacing: 10) {
                ProgressRing(progress: store.progress(for: day), lineWidth: 7)
                    .frame(width: 64, height: 64)
                Button {
                    do {
                        shareFile = ShareFile(url: try Exporter.dayPDF(day: day, store: store))
                    } catch {
                        exportError = error.localizedDescription
                    }
                } label: {
                    Label("Share day", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 40)
                }
                .buttonStyle(.bordered)
            }
        }
        .sheet(item: $shareFile) { file in ShareSheet(items: [file.url]) }
        .alert("Could not export", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(exportError ?? "")
        }
    }
}

/// Start-of-session reminder to reread the error log from earlier days.
struct ErrorLogReminder: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay
    @State private var showLog = false

    var body: some View {
        let earlier = store.earlierErrorEntries(before: day.id)
        if !earlier.isEmpty, !store.dayState(day.id).errorLogReviewed {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: "book.pages")
                    .font(.title2)
                    .foregroundStyle(Theme.color(.wrong))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Reread your error log first").font(.headline)
                    Text("\(earlier.count) \(earlier.count == 1 ? "entry" : "entries") from earlier sessions.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.mutedInk)
                }
                Spacer()
                Button("Open log") { showLog = true }
                    .buttonStyle(.bordered)
                Button("Done rereading") {
                    store.updateDay(day.id) { $0.errorLogReviewed = true }
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.color(.wrong))
            }
            .sheetSurface(padding: 16)
            .sheet(isPresented: $showLog) {
                NavigationStack {
                    ErrorLogList(entries: earlier.sorted { $0.createdAt > $1.createdAt })
                        .navigationTitle("Error log")
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showLog = false }
                            }
                        }
                }
            }
        }
    }
}

/// One problem in a list; opens the workspace.
struct ProblemRow: View {
    @Environment(StudyStore.self) private var store
    let ref: Attempt.Ref
    var showSection = false

    var body: some View {
        let attempt = store.attempt(ref)
        let problem = ProblemRef(ref.problem)
        NavigationLink(value: ref) {
            HStack(spacing: 14) {
                ProblemBadge(key: ref.problem, size: 18)
                VStack(alignment: .leading, spacing: 3) {
                    if showSection { Text(ref.section.title).eyebrowStyle() }
                    Text(ProblemCatalog.topic(for: ref.problem) ?? problem.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    HStack(spacing: 10) {
                        let parts = problem.checklistParts
                        if !parts.isEmpty {
                            Text("\(attempt.partsDone.filter { parts.contains($0) }.count)/\(parts.count) parts")
                        }
                        if attempt.hasDrawing { Label("Ink", systemImage: "scribble") }
                        if attempt.doneAttempting { Label("Attempted", systemImage: "hand.raised.fill") }
                        if problem.isCalculator { Label("Calculator", systemImage: "function") }
                        if !Reference.traps(for: ref.problem).isEmpty {
                            Label("Trap", systemImage: "exclamationmark.triangle")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.mutedInk)
                    .labelStyle(.titleAndIcon)
                }
                Spacer(minLength: 8)
                StatusChip(status: attempt.status)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.mutedInk)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A bordered stack of rows separated by hairlines.
struct RowGroup<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if index > 0 { Divider().padding(.leading, 16) }
                row(item)
            }
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
    }
}
