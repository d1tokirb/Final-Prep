import SwiftUI

struct ReferencePage<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Reference").eyebrowStyle()
                    Text(title).font(Theme.display(34, weight: .bold))
                    Text(subtitle).font(.body).foregroundStyle(Theme.mutedInk)
                }
                content
            }
            .padding(24)
            .frame(maxWidth: 1040)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.backdrop)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Toolkit

struct ToolkitView: View {
    @State private var topic = "All"

    private var topics: [String] {
        var seen: [String] = []
        for card in Reference.flashcards where !seen.contains(card.topic) { seen.append(card.topic) }
        return ["All"] + seen
    }

    private var cards: [Flashcard] {
        topic == "All" ? Reference.flashcards : Reference.flashcards.filter { $0.topic == topic }
    }

    var body: some View {
        ReferencePage(title: "Toolkit", subtitle: "Facts to know cold. The warm-up quiz draws from these cards.") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Flashcards").font(Theme.display(22))
                    Spacer()
                    Picker("Topic", selection: $topic) {
                        ForEach(topics, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
                FlashcardDeck(cards: cards)
            }
            .sheetSurface()

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 380), spacing: 16, alignment: .top)], spacing: 16) {
                ForEach(Reference.toolkit) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(section.title).font(.headline)
                        ForEach(section.points, id: \.self) { point in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Circle().fill(Theme.accent).frame(width: 5, height: 5)
                                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                                Text(point).fixedSize(horizontal: false, vertical: true)
                            }
                            .font(.subheadline)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                    .sheetSurface(padding: 16)
                }
            }
        }
    }
}

// MARK: - Point traps

struct TrapsView: View {
    var body: some View {
        ReferencePage(title: "Point Traps",
                      subtitle: "Each trap also appears as a banner on its problem's canvas screen.") {
            VStack(spacing: 0) {
                HStack {
                    Text("Problem").frame(width: 110, alignment: .leading)
                    Text("The trap").frame(maxWidth: .infinity, alignment: .leading)
                    Text("What to do").frame(maxWidth: .infinity, alignment: .leading)
                }
                .eyebrowStyle()
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                Divider()
                ForEach(Array(Reference.traps.enumerated()), id: \.element.id) { index, trap in
                    HStack(alignment: .top) {
                        Text(trap.label)
                            .font(Theme.display(17, weight: .bold))
                            .frame(width: 110, alignment: .leading)
                        Text(trap.trap).frame(maxWidth: .infinity, alignment: .leading)
                        Text(trap.fix).fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(16)
                    .background(index.isMultiple(of: 2) ? Color.clear : Theme.backdrop.opacity(0.6))
                    if index < Reference.traps.count - 1 { Divider() }
                }
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: Theme.corner))

            VStack(alignment: .leading, spacing: 10) {
                Text("Sketch checklist").font(.headline)
                Text("On every sketching problem (12, 13, 20, 26, 30 to 34, 36, 40): \(Reference.sketchRule)")
                    .font(.subheadline)
                ForEach(Reference.sketchChecklist, id: \.self) { item in
                    Label(item, systemImage: "checkmark.square").font(.subheadline)
                }
            }
            .sheetSurface(padding: 16)
        }
    }
}

// MARK: - Calculator

struct CalculatorView: View {
    var body: some View {
        ReferencePage(title: "Calculator questions",
                      subtitle: "Problems 44 to 46 are the only ones where a calculator is allowed.") {
            ForEach(Reference.calculatorProblems) { problem in
                HStack(alignment: .top, spacing: 16) {
                    ProblemBadge(key: "\(problem.number)", size: 20)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(problem.name).font(.headline)
                        Text(problem.setup).font(.system(.body, design: .monospaced))
                        Text(problem.result)
                            .font(Theme.display(22, weight: .bold))
                            .foregroundStyle(Theme.accent)
                        Text("Retry: \(problem.retryIdea)").font(.subheadline).foregroundStyle(Theme.mutedInk)
                    }
                    Spacer(minLength: 0)
                }
                .sheetSurface(padding: 16)
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Tips").font(.headline)
                ForEach(Array(Reference.calculatorTips.enumerated()), id: \.offset) { index, tip in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(index + 1).").font(.subheadline.weight(.bold)).foregroundStyle(Theme.color(.shaky))
                        Text(tip).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .sheetSurface(padding: 16)
        }
    }
}

// MARK: - Error log tab

struct ErrorLogTab: View {
    @Environment(StudyStore.self) private var store
    @State private var editing: ErrorLogEntry?

    var body: some View {
        let grouped = Dictionary(grouping: store.errorLog, by: \.dayID)
        let dayIDs = grouped.keys.sorted { Schedule.index(of: $0) > Schedule.index(of: $1) }
        ReferencePage(title: "Error log",
                      subtitle: "\(store.errorLog.count) \(store.errorLog.count == 1 ? "entry" : "entries"). Reread this at the start of every session.") {
            if dayIDs.isEmpty {
                ContentUnavailableView("No entries yet", systemImage: "book.pages",
                                       description: Text("Every Wrong problem gets an entry during the Error log phase."))
                    .sheetSurface()
            }
            ForEach(dayIDs, id: \.self) { dayID in
                VStack(alignment: .leading, spacing: 10) {
                    Text(Schedule.day(dayID)?.shortTitle ?? dayID).font(.headline)
                    ForEach(grouped[dayID] ?? []) { entry in
                        ErrorEntryCard(entry: entry)
                            .contextMenu {
                                Button("Edit", systemImage: "pencil") { editing = entry }
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    store.deleteErrorEntry(entry)
                                }
                            }
                            .onTapGesture { editing = entry }
                    }
                }
            }
        }
        .sheet(item: $editing) { entry in
            NavigationStack {
                ScrollView {
                    ErrorEntryEditor(ref: Attempt.Ref(dayID: entry.dayID, section: section(of: entry), problem: entry.problem),
                                     existing: entry)
                        .padding(24)
                }
                .background(Theme.backdrop)
                .navigationTitle("Edit entry")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { editing = nil }
                    }
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Delete", role: .destructive) {
                            store.deleteErrorEntry(entry)
                            editing = nil
                        }
                    }
                }
            }
        }
    }

    private func section(of entry: ErrorLogEntry) -> AttemptSection {
        store.data.attempts[entry.attemptID]?.section ?? .cold
    }
}
