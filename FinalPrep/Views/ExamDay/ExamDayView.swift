import SwiftUI

/// Exam strategy and checklists. On Wed 12/16 this is the only screen for the day.
struct ExamDayView: View {
    enum Mode { case examDay, reference }

    @Environment(StudyStore.self) private var store
    let mode: Mode

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                strategy
                if mode == .reference { NightBeforeChecklist() }
                morning
                if mode == .examDay { errorLogSkim }
            }
            .padding(24)
            .frame(maxWidth: 1040)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.backdrop)
        .navigationTitle("Exam Day")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(mode == .examDay ? "Wed 12/16 · Final exam" : "Math 1510 final · Wed 12/16").eyebrowStyle()
            Text(mode == .examDay ? "Today is the final." : "Exam Day plan")
                .font(Theme.display(34, weight: .bold))
            Text("Seven steps, in order. Bank the quick points first and leave the calculator questions for last.")
                .font(.body)
                .foregroundStyle(Theme.mutedInk)
        }
    }

    private var strategy: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(Reference.examStrategy.enumerated()), id: \.element.id) { index, step in
                HStack(alignment: .top, spacing: 16) {
                    Text("\(index + 1)")
                        .font(Theme.display(26, weight: .bold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 32, alignment: .trailing)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.title).font(.headline)
                        Text(step.detail).font(.body).foregroundStyle(Color.primary.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
                if index < Reference.examStrategy.count - 1 { Divider().padding(.leading, 64) }
            }
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
    }

    private var morning: some View {
        VStack(alignment: .leading, spacing: 12) {
            PanelHeader(title: "Morning of Dec 16")
            VStack(spacing: 0) {
                ForEach(Reference.morningOf) { item in
                    ChecklistRow(text: item.text, isOn: store.isChecked(item.id, on: Schedule.examDayID)) {
                        store.toggleChecked(item.id, on: Schedule.examDayID)
                    }
                    .padding(.horizontal, 16)
                    if item.id != Reference.morningOf.last?.id { Divider().padding(.leading, 16) }
                }
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
            .overlay(RoundedRectangle(cornerRadius: Theme.corner).strokeBorder(Theme.rule, lineWidth: 1))
        }
    }

    private var errorLogSkim: some View {
        VStack(alignment: .leading, spacing: 12) {
            PanelHeader(title: "Error log", subtitle: "A last skim. Read the rules, not the problems.")
            let entries = store.errorLog
            if entries.isEmpty {
                Text("No entries yet.").foregroundStyle(Theme.mutedInk).sheetSurface(padding: 16)
            } else {
                ForEach(entries) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        ProblemBadge(key: entry.problem, size: 15)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.fixRule.isEmpty ? "—" : entry.fixRule).font(.body.weight(.semibold))
                            Text(entry.whatIDid).font(.subheadline).foregroundStyle(Theme.mutedInk)
                        }
                        Spacer(minLength: 0)
                    }
                    .sheetSurface(padding: 14)
                }
            }
        }
    }
}
