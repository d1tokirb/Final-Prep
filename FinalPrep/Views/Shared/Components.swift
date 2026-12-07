import SwiftUI
import UIKit

/// The problem number set like an exam booklet label.
struct ProblemBadge: View {
    let key: String
    var size: CGFloat = 22

    var body: some View {
        Text(key)
            .font(Theme.display(size, weight: .bold))
            .monospacedDigit()
            .frame(minWidth: size * 2.2, minHeight: size * 1.8)
            .padding(.horizontal, 4)
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.85), lineWidth: 1.5))
            .accessibilityLabel("Problem \(key)")
    }
}

struct StatusChip: View {
    let status: ProblemStatus?

    var body: some View {
        if let status {
            Label(status.title, systemImage: status.symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Theme.color(status), in: Capsule())
        } else {
            Text("Not marked")
                .font(.subheadline)
                .foregroundStyle(Theme.mutedInk)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .overlay(Capsule().strokeBorder(Theme.rule, lineWidth: 1))
        }
    }
}

/// Three large buttons for Right, Shaky and Wrong. Tapping the selected one clears it.
struct StatusPicker: View {
    let selection: ProblemStatus?
    var compact = false
    let onSelect: (ProblemStatus?) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(ProblemStatus.allCases) { status in
                let isOn = selection == status
                Button {
                    onSelect(isOn ? nil : status)
                } label: {
                    Label(status.title, systemImage: status.symbol)
                        .font((compact ? Font.subheadline : Font.body).weight(.semibold))
                        .frame(minWidth: compact ? 84 : 110, minHeight: compact ? 40 : Theme.minTap)
                        .foregroundStyle(isOn ? Color.white : Theme.color(status))
                        .background(isOn ? Theme.color(status) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.color(status), lineWidth: 1.5))
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityHint(status.detail)
            }
        }
    }
}

struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 5
    var tint: Color = Theme.accent

    var body: some View {
        ZStack {
            Circle().stroke(tint.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.35), value: progress)
            if progress >= 1 {
                Image(systemName: "checkmark")
                    .font(.system(size: lineWidth * 2.2, weight: .bold))
                    .foregroundStyle(tint)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(Int((progress * 100).rounded())) percent complete")
    }
}

/// A left-ruled note used for rules, traps and tips.
struct Banner: View {
    let title: String
    let message: String
    var symbol = "info.circle"
    var tint: Color = Theme.accent

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.bold))
                Text(message).font(.subheadline).foregroundStyle(Color.primary.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(tint.opacity(0.08))
        .overlay(alignment: .leading) { Rectangle().fill(tint).frame(width: 4) }
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

struct StatusCountsView: View {
    let counts: [ProblemStatus: Int]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(ProblemStatus.allCases) { status in
                VStack(spacing: 2) {
                    Text("\(counts[status] ?? 0)")
                        .font(Theme.display(34, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.color(status))
                    Text(status.title).eyebrowStyle()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Theme.color(status).opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

struct ChecklistRow: View {
    let text: String
    let isOn: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 14) {
                Image(systemName: isOn ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(isOn ? Theme.accent : Theme.mutedInk)
                Text(text)
                    .font(.body)
                    .strikethrough(isOn, color: Theme.mutedInk)
                    .foregroundStyle(isOn ? Theme.mutedInk : .primary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: Theme.minTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Countdown for a phase. Counts past zero as overtime.
struct PhaseTimerView: View {
    @Environment(StudyStore.self) private var store
    let dayID: String
    let key: String
    let minutes: Int
    var label = "Timer"

    private var duration: Double { Double(minutes * 60) }

    var body: some View {
        let running = store.isRunning(dayID: dayID, key: key)
        TimelineView(.periodic(from: .now, by: running ? 0.5 : 60)) { context in
            let elapsed = store.elapsed(dayID: dayID, key: key, at: context.date)
            let remaining = duration - elapsed
            // One row when it fits; on narrow widths (iPad mini portrait, sidebar open,
            // Split View) the buttons move under the time instead of squeezing it.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 18) {
                    readout(elapsed: elapsed, remaining: remaining)
                    Spacer(minLength: 8)
                    controls(running: running, remaining: remaining)
                }
                VStack(alignment: .leading, spacing: 14) {
                    readout(elapsed: elapsed, remaining: remaining)
                    controls(running: running, remaining: remaining)
                }
            }
        }
        .sheetSurface(padding: 16)
    }

    @ViewBuilder
    private func readout(elapsed: Double, remaining: Double) -> some View {
        HStack(spacing: 18) {
            ProgressRing(progress: duration > 0 ? elapsed / duration : 0, lineWidth: 6,
                         tint: remaining < 0 ? Theme.color(.shaky) : Theme.accent)
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 0) {
                Text(label).eyebrowStyle()
                    .lineLimit(1)
                Text(remaining >= 0 ? Self.format(remaining) : "+" + Self.format(-remaining))
                    .font(Theme.timerFont)
                    .foregroundStyle(remaining < 0 ? Theme.color(.shaky) : .primary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                Text(remaining < 0 ? "Over time" : "of \(minutes) min")
                    .font(.caption)
                    .foregroundStyle(Theme.mutedInk)
                    .lineLimit(1)
            }
            .fixedSize()
        }
    }

    @ViewBuilder
    private func controls(running: Bool, remaining: Double) -> some View {
        HStack(spacing: 10) {
            Button {
                if running { store.pauseTimer() } else { store.startTimer(dayID: dayID, key: key) }
            } label: {
                Label(running ? "Pause" : (store.elapsed(dayID: dayID, key: key) > 0 ? "Resume" : "Start"),
                      systemImage: running ? "pause.fill" : "play.fill")
                    .lineLimit(1)
                    .frame(minWidth: 110, minHeight: Theme.minTap)
            }
            .buttonStyle(.borderedProminent)

            Button {
                store.skipTimer(dayID: dayID, key: key, duration: duration)
            } label: {
                Label("Skip", systemImage: "forward.end.fill")
                    .lineLimit(1)
                    .frame(minHeight: Theme.minTap)
            }
            .buttonStyle(.bordered)
            .disabled(remaining <= 0)

            Menu {
                Button("Reset timer", systemImage: "arrow.counterclockwise", role: .destructive) {
                    store.resetTimer(dayID: dayID, key: key)
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title2)
                    .frame(width: Theme.minTap, height: Theme.minTap)
            }
            .accessibilityLabel("More timer options")
        }
    }

    static func format(_ seconds: Double) -> String {
        let total = Int(seconds.rounded(.down))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

struct ShareFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Section heading used inside phase panels.
struct PanelHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(Theme.display(22))
            if let subtitle {
                Text(subtitle).font(.subheadline).foregroundStyle(Theme.mutedInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
