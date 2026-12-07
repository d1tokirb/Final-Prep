import SwiftUI

/// Progress across all nine study days.
struct OverviewView: View {
    @Environment(StudyStore.self) private var store
    let open: (String) -> Void

    private var daysToFinal: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let exam = Schedule.date(from: Schedule.examDayID)
        return max(0, calendar.dateComponents([.day], from: today, to: exam).day ?? 0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .center, spacing: 28) {
                    ZStack {
                        ProgressRing(progress: store.overallProgress, lineWidth: 12)
                        VStack(spacing: 0) {
                            Text("\(Int((store.overallProgress * 100).rounded()))%")
                                .font(Theme.display(34, weight: .bold))
                                .monospacedDigit()
                            Text("of the plan").font(.caption).foregroundStyle(Theme.mutedInk)
                        }
                    }
                    .frame(width: 150, height: 150)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Math 1510 · College Algebra").eyebrowStyle()
                        Text(daysToFinal == 0 ? "The final is today." : "\(daysToFinal) \(daysToFinal == 1 ? "day" : "days") to the final")
                            .font(Theme.display(34, weight: .bold))
                        Text("Wed Dec 16, 2026. Nine study sessions, each warm-up, cold attempt, triage and error log.")
                            .foregroundStyle(Theme.mutedInk)
                    }
                }
                .sheetSurface(padding: 24)

                VStack(alignment: .leading, spacing: 10) {
                    Text("All marks so far").eyebrowStyle()
                    StatusCountsView(counts: store.allStatusCounts)
                    Text("\(store.data.errorLog.count) error-log \(store.data.errorLog.count == 1 ? "entry" : "entries")")
                        .font(.subheadline)
                        .foregroundStyle(Theme.mutedInk)
                }

                Text("Days").font(Theme.display(22))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                    ForEach(Schedule.days) { day in
                        Button {
                            open(day.id)
                        } label: {
                            DayTile(day: day)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 1040)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.backdrop)
        .navigationTitle("Overview")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DayTile: View {
    @Environment(StudyStore.self) private var store
    let day: StudyDay

    var body: some View {
        let isToday = store.highlightToday && day.id == store.todayID
        HStack(alignment: .top, spacing: 14) {
            ProgressRing(progress: store.progress(for: day), lineWidth: 5)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(day.shortTitle).font(.headline)
                    if isToday {
                        Text("Today").font(.caption2.weight(.bold)).foregroundStyle(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Theme.accent, in: Capsule())
                    }
                }
                Text(day.focus)
                    .font(.subheadline)
                    .foregroundStyle(Theme.mutedInk)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner)
            .strokeBorder(isToday ? Theme.accent : Theme.rule, lineWidth: isToday ? 2 : 1))
        .contentShape(RoundedRectangle(cornerRadius: Theme.corner))
    }
}

struct SettingsView: View {
    @Environment(StudyStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        Form {
            Section {
                Toggle(isOn: $store.pencilOnly) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pencil-only drawing")
                        Text("On: only Apple Pencil draws, so your palm and fingers scroll. Off: fingers draw too, which the Simulator needs.")
                            .font(.caption)
                            .foregroundStyle(Theme.mutedInk)
                    }
                }
                .frame(minHeight: Theme.minTap)
            } header: {
                Text("Canvas")
            }

            Section {
                Toggle(isOn: $store.highlightToday) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Highlight today")
                        Text("Picks the study day by the iPad's date. Today it is \(Schedule.day(store.todayID)?.shortTitle ?? "").")
                            .font(.caption)
                            .foregroundStyle(Theme.mutedInk)
                    }
                }
                .frame(minHeight: Theme.minTap)
            } header: {
                Text("Plan")
            }

            Section {
                Button("Reset all progress", role: .destructive) { confirmReset = true }
                    .frame(minHeight: Theme.minTap)
            } footer: {
                Text("Deletes every drawing, status, checklist, timer and error-log entry on this iPad.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { store.resetAllProgress() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }
}
