import SwiftUI

struct CardsView: View {
    @ObservedObject var model: StudyModel
    let curriculum: Curriculum
    let onReview: ([LessonCard]) -> Void

    var body: some View {
        ScrollView {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                cardGroups(at: context.date)
            }
            .padding(20)
        }
        .background(StudyColor.background)
        .navigationTitle("Karten")
    }

    private func cardGroups(at date: Date) -> some View {
        let unlocked = model.progress.unlockedCards(in: curriculum)
        let due = model.progress.dueCards(in: curriculum, at: date)
        let groups = Dictionary(grouping: unlocked, by: \.lessonID)

        return VStack(alignment: .leading, spacing: 14) {
            if unlocked.isEmpty {
                Label("Deine Karten werden hier angezeigt, sobald du die erste Lektion abschließt.",
                      systemImage: "lock")
                    .studyPanel()
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Fällige Karten", systemImage: "clock")
                        .font(.headline)
                    if due.isEmpty {
                        Text("Aktuell ist keine Wiederholung fällig.")
                            .foregroundStyle(.secondary)
                    } else {
                        Button(due.count == 1 ? "1 Karte üben" : "\(due.count) Karten üben") {
                            onReview(due)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .studyPanel()

                ForEach(curriculum.lessons) { reference in
                    if let cards = groups[reference.id] {
                        Button {
                            onReview(cards)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(reference.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(cards.count == 1 ? "1 Karte" : "\(cards.count) Karten")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(StudyColor.accent)
                                    .accessibilityHidden(true)
                            }
                            .studyPanel()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct CardSession: Identifiable {
    let id = UUID()
    let cards: [LessonCard]
}

struct CardSessionView: View {
    @ObservedObject var model: StudyModel
    let session: CardSession
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var showsAnswer = false

    private var ratings: some View {
        ForEach(ReviewRating.allCases, id: \.self) { rating in
            Button(rating.title) {
                if session.cards.indices.contains(index), model.rate(session.cards[index], as: rating) {
                    index += 1
                    showsAnswer = false
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if session.cards.indices.contains(index) {
                    let item = session.cards[index]
                    ProgressView(value: Double(index + 1), total: Double(session.cards.count)) {
                        Text("Karte \(index + 1) von \(session.cards.count)")
                            .font(.subheadline)
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        if let title = model.curriculum?.lessons.first(where: { $0.id == item.lessonID })?.title {
                            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(StudyColor.accent)
                        }
                        Text(item.card.prompt)
                            .font(.title2.bold())
                        if showsAnswer {
                            Divider()
                            Text(item.card.answer)
                                .font(.body)
                        }
                    }
                    .studyPanel()
                    if showsAnswer {
                        ViewThatFits(in: .horizontal) {
                            HStack { ratings }
                                .fixedSize(horizontal: true, vertical: false)
                            VStack(alignment: .leading) { ratings }
                        }
                    } else {
                        Button("Antwort anzeigen") { showsAnswer = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Runde abgeschlossen", systemImage: "checkmark.circle.fill")
                            .font(.title2.bold())
                        Text("Die nächste Wiederholung richtet sich nach deinen Antworten.")
                            .foregroundStyle(.secondary)
                        Button("Fertig") { dismiss() }
                            .buttonStyle(.borderedProminent)
                    }
                    .studyPanel()
                }
            }
            .padding(20)
        }
        .background(StudyColor.background)
        .navigationTitle("Karten üben")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Schließen") { dismiss() }
            }
        }
    }
}
