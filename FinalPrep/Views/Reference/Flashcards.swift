import SwiftUI

/// One card at a time: tap to reveal the answer, then move on.
struct FlashcardDeck: View {
    let cards: [Flashcard]
    @State private var order: [Flashcard] = []
    @State private var index = 0
    @State private var revealed = false

    private var current: Flashcard? { order.isEmpty ? nil : order[index % order.count] }

    var body: some View {
        VStack(spacing: 14) {
            if let card = current {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { revealed.toggle() }
                } label: {
                    VStack(spacing: 14) {
                        Text(card.topic).eyebrowStyle()
                        Text(card.front)
                            .font(Theme.display(40, weight: .bold))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.5)
                        if revealed {
                            Rectangle().fill(Theme.rule).frame(width: 80, height: 1)
                            Text(card.back)
                                .font(Theme.display(28, weight: .regular))
                                .foregroundStyle(Theme.accent)
                                .multilineTextAlignment(.center)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        } else {
                            Text("Tap to reveal")
                                .font(.subheadline)
                                .foregroundStyle(Theme.mutedInk)
                        }
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity, minHeight: 230)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(revealed ? Theme.accent : Theme.rule,
                                                                              lineWidth: revealed ? 2 : 1))
                    .contentShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(revealed ? "\(card.front). Answer: \(card.back)" : "\(card.front). Tap to reveal")

                HStack {
                    Button {
                        move(-1)
                    } label: {
                        Label("Back", systemImage: "chevron.left").frame(minHeight: Theme.minTap)
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                    Text("\(index % order.count + 1) of \(order.count)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Theme.mutedInk)
                    Spacer()
                    Button {
                        order.shuffle()
                        index = 0
                        revealed = false
                    } label: {
                        Label("Shuffle", systemImage: "shuffle").frame(minHeight: Theme.minTap)
                    }
                    .buttonStyle(.bordered)
                    Button {
                        move(1)
                    } label: {
                        Label("Next", systemImage: "chevron.right").frame(minWidth: 90, minHeight: Theme.minTap)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .onAppear {
            if order.isEmpty { order = cards.shuffled() }
        }
        .onChange(of: cards) { _, newValue in
            order = newValue.shuffled()
            index = 0
            revealed = false
        }
    }

    private func move(_ step: Int) {
        guard !order.isEmpty else { return }
        revealed = false
        index = (index + step + order.count) % order.count
    }
}

/// The 5-minute toolkit self-quiz inside the warm-up.
struct ToolkitQuizCard: View {
    let dayID: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelHeader(title: "Toolkit self-quiz", subtitle: "5 minutes. One fact at a time, tap to reveal, move on.")
            PhaseTimerView(dayID: dayID, key: "quiz", minutes: 5, label: "Quiz")
            FlashcardDeck(cards: Reference.flashcards)
        }
    }
}
