import SwiftUI

enum Destination: Hashable {
    case overview
    case day(String)
    case errorLog
    case toolkit
    case traps
    case calculator
    case examDay
    case settings
}

struct RootView: View {
    @Environment(StudyStore.self) private var store
    @State private var selection: Destination?
    @State private var columnVisibility = NavigationSplitViewVisibility.automatic

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            Sidebar(selection: $selection)
                .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 340)
        } detail: {
            NavigationStack {
                detail
                    .navigationDestination(for: Attempt.Ref.self) { ref in
                        ProblemWorkspace(ref: ref)
                    }
            }
            .id(selection)
        }
        .id(store.resetToken)
        .onAppear {
            if selection == nil { selection = .day(store.todayID) }
        }
        .alert("Saved progress", isPresented: Binding(get: { store.loadWarning != nil },
                                                      set: { if !$0 { store.dismissLoadWarning() } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.loadWarning ?? "")
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch selection ?? .day(store.todayID) {
        case .overview: OverviewView { selection = .day($0) }
        case .day(let id):
            if let day = Schedule.day(id) { DayView(day: day) } else { Text("Unknown day") }
        case .errorLog: ErrorLogTab()
        case .toolkit: ToolkitView()
        case .traps: TrapsView()
        case .calculator: CalculatorView()
        case .examDay: ExamDayView(mode: .reference)
        case .settings: SettingsView()
        }
    }
}

private struct Sidebar: View {
    @Environment(StudyStore.self) private var store
    @Binding var selection: Destination?

    var body: some View {
        List(selection: $selection) {
            Section {
                Label("Overview", systemImage: "circle.dashed.inset.filled")
                    .tag(Optional(Destination.overview))
            }
            Section("Plan") {
                ForEach(Schedule.days) { day in
                    DaySidebarRow(day: day)
                        .tag(Optional(Destination.day(day.id)))
                }
            }
            Section("Reference") {
                Label {
                    HStack {
                        Text("Error log")
                        Spacer()
                        if !store.data.errorLog.isEmpty {
                            Text("\(store.data.errorLog.count)").monospacedDigit().foregroundStyle(Theme.mutedInk)
                        }
                    }
                } icon: {
                    Image(systemName: "book.pages")
                }
                .tag(Optional(Destination.errorLog))
                Label("Toolkit", systemImage: "rectangle.on.rectangle.angled").tag(Optional(Destination.toolkit))
                Label("Point Traps", systemImage: "exclamationmark.triangle").tag(Optional(Destination.traps))
                Label("Calculator 44–46", systemImage: "function").tag(Optional(Destination.calculator))
                Label("Exam Day", systemImage: "flag.checkered").tag(Optional(Destination.examDay))
            }
            Section {
                Label("Settings", systemImage: "gearshape").tag(Optional(Destination.settings))
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Final Prep")
    }
}

private struct DaySidebarRow: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        let isToday = store.highlightToday && day.id == store.todayID
        HStack(spacing: 12) {
            ProgressRing(progress: store.progress(for: day), lineWidth: 3.5)
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(day.shortTitle).font(.body.weight(isToday ? .bold : .medium))
                    if isToday {
                        Text("TODAY")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(Theme.accent)
                    }
                }
                Text(day.kind == .mock ? "Mock final" : day.kind == .exam ? "Final exam" : day.focus)
                    .font(.caption)
                    .foregroundStyle(Theme.mutedInk)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityHint(isToday ? "Today" : "")
    }
}
