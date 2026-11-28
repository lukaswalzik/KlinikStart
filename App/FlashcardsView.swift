import SwiftUI

struct FlashcardsView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle
    let onStartSession: (String, [DeckCard]) -> Void

    private var dueCards: [DeckCard] {
        store.progress.dueCards(in: bundle)
    }

    private var flaggedCards: [DeckCard] {
        bundle.allDeckCards.filter { store.progress.flaggedCardIDs.contains($0.id) }
    }

    private var masteredCount: Int {
        store.progress.masteredCardCount(in: bundle)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                dueHeroCard
                statsStrip

                if !flaggedCards.isEmpty {
                    Button {
                        onStartSession("Gemerkte Karten", flaggedCards)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "star.fill")
                                .font(.headline)
                                .foregroundStyle(Theme.amber)
                                .frame(width: 40, height: 40)
                                .background(Theme.amberTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Gemerkte & schwierige Karten")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("\(flaggedCards.count) Karten gezielt wiederholen")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.textMuted)
                        }
                        .clinicalCard(padding: 15)
                    }
                    .buttonStyle(.plain)
                }

                SectionHeaderLabel(
                    title: "Stapel nach Phase",
                    subtitle: "Du kannst jederzeit jeden Themenbereich auch direkt abfragen",
                    icon: "square.stack.3d.up.fill"
                )

                ForEach(bundle.phases) { phase in
                    phaseDeckRow(phase)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Theme.canvas)
        .navigationTitle("Karteikarten")
    }

    private var dueHeroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                CategoryPill(text: "SPACED REPETITION · SM-2", color: .white, tint: Color.white.opacity(0.18))
                Spacer()
                Text("\(bundle.allDeckCards.count) Karten gesamt")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.8))
            }

            if dueCards.isEmpty {
                Text("Keine fälligen Karten")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                Text("Schließe Lektionen ab oder starte direkt einen beliebigen Themen-Stapel unten.")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                Button {
                    let mixed = Array(bundle.allDeckCards.shuffled().prefix(15))
                    onStartSession("Gemischtes Training", mixed)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "shuffle")
                        Text("15 gemischte Karten trainieren")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(Theme.primaryDeep)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(.white, in: Capsule())
                }
            } else {
                Text("\(dueCards.count) Karten fällig")
                    .font(.title.weight(.bold))
                    .foregroundStyle(.white)
                Text("Kurze tägliche Wiederholung verankert Normwerte, Red Flags und Dosierungen dauerhaft.")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                Button {
                    onStartSession("Fällige Karten", Array(dueCards.prefix(30)))
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                        Text("Fällige Runde starten")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(Theme.primaryDeep)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(.white, in: Capsule())
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x1D4ED8), Color(hex: 0x0F3A7D)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    private var statsStrip: some View {
        HStack(spacing: 10) {
            MiniStatCard(title: "Heute geübt", value: "\(store.progress.reviewsToday())", color: Theme.primary)
            MiniStatCard(title: "Sicher gelernt", value: "\(masteredCount)", color: Theme.emerald)
            MiniStatCard(title: "Gemerkt", value: "\(flaggedCards.count)", color: Theme.amber)
        }
    }

    private func phaseDeckRow(_ phase: Phase) -> some View {
        let cards = bundle.allDeckCards.filter { $0.phaseID == phase.id }
        let reviewed = cards.filter { store.progress.schedules[$0.id] != nil }.count
        let color = Theme.accent(named: phase.accent)
        let tint = Theme.accentTint(named: phase.accent)

        return Button {
            onStartSession(phase.title, cards.shuffled())
        } label: {
            HStack(spacing: 13) {
                Image(systemName: phase.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 42, height: 42)
                    .background(tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(phase.months) · \(phase.title)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(cards.count) Karten · \(reviewed) bereits geübt")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                Spacer()

                Image(systemName: "play.circle.fill")
                    .font(.title3)
                    .foregroundStyle(color)
            }
            .clinicalCard(padding: 15, cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }
}

private struct MiniStatCard: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.border.opacity(0.8), lineWidth: 1)
                )
        )
    }
}

// MARK: - Interactive 3D-Flip SM-2 Flashcard Session

struct FlashcardSessionView: View {
    @ObservedObject var store: StudyStore
    let config: FlashcardSessionConfig
    @Environment(\.dismiss) private var dismiss

    @State private var queue: [DeckCard] = []
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var reviewedInSession = 0
    @State private var againCount = 0

    var body: some View {
        VStack(spacing: 0) {
            if currentIndex < queue.count {
                let item = queue[currentIndex]
                let schedule = store.progress.schedules[item.id]
                let isFlagged = store.progress.flaggedCardIDs.contains(item.id)

                VStack(spacing: 16) {
                    // Top Progress
                    VStack(spacing: 8) {
                        HStack {
                            Text("Karte \(currentIndex + 1) von \(queue.count)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(Theme.textSecondary)
                            Spacer()
                            Button {
                                Haptics.light()
                                store.toggleFlag(for: item.id)
                            } label: {
                                Label(isFlagged ? "Gemerkt" : "Merken", systemImage: isFlagged ? "star.fill" : "star")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(isFlagged ? Theme.amber : Theme.textSecondary)
                            }
                        }
                        ProgressView(value: Double(currentIndex + 1), total: Double(max(1, queue.count)))
                            .tint(Theme.primary)
                    }

                    // 3D Flip Card
                    ZStack {
                        flashcardFace(
                            badge: item.card.tag,
                            lessonTitle: item.lessonTitle,
                            label: "FRAGE",
                            text: item.card.front,
                            hint: "Tippen zum Umdrehen",
                            isAnswer: false
                        )
                        .opacity(isFlipped ? 0 : 1)
                        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))

                        flashcardFace(
                            badge: item.card.tag,
                            lessonTitle: item.lessonTitle,
                            label: "ANTWORT",
                            text: item.card.back,
                            hint: "Wie sicher saß die Antwort?",
                            isAnswer: true
                        )
                        .opacity(isFlipped ? 1 : 0)
                        .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
                    }
                    .frame(maxHeight: .infinity)
                    .onTapGesture {
                        Haptics.light()
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                            isFlipped.toggle()
                        }
                    }

                    // Bottom Rating Controls
                    if isFlipped {
                        HStack(spacing: 8) {
                            ForEach(CardRating.allCases) { rating in
                                ratingButton(rating: rating, item: item, previous: schedule)
                            }
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        Button {
                            Haptics.light()
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                                isFlipped = true
                            }
                        } label: {
                            Text("Antwort zeigen")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.primary)
                    }
                }
                .padding(18)
            } else {
                sessionCompleteView
            }
        }
        .background(Theme.canvas)
        .navigationTitle(config.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Beenden") { dismiss() }
            }
        }
        .onAppear {
            if queue.isEmpty {
                queue = config.cards
            }
        }
    }

    private func flashcardFace(badge: String, lessonTitle: String, label: String, text: String, hint: String, isAnswer: Bool) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                CategoryPill(
                    text: badge,
                    color: isAnswer ? Theme.emerald : Theme.primary,
                    tint: isAnswer ? Theme.emeraldTint : Theme.primaryTint
                )
                Spacer()
                Text(label)
                    .font(.caption2.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(isAnswer ? Theme.emerald : Theme.textMuted)
            }

            Text(lessonTitle)
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.textSecondary)

            Spacer(minLength: 8)

            ScrollView {
                Text(text)
                    .font(isAnswer ? .title3.weight(.medium) : .title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 8)

            HStack {
                Image(systemName: isAnswer ? "hand.thumbsup" : "hand.tap")
                    .font(.caption)
                Text(hint)
                    .font(.caption)
            }
            .foregroundStyle(Theme.textMuted)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(isAnswer ? Theme.emerald.opacity(0.45) : Theme.border, lineWidth: isAnswer ? 1.5 : 1)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
        )
    }

    private func ratingButton(rating: CardRating, item: DeckCard, previous: CardSchedule?) -> some View {
        let color: Color
        let tint: Color
        switch rating {
        case .again:
            color = Theme.crimson
            tint = Theme.crimsonTint
        case .hard:
            color = Theme.amber
            tint = Theme.amberTint
        case .good:
            color = Theme.primary
            tint = Theme.primaryTint
        case .easy:
            color = Theme.emerald
            tint = Theme.emeraldTint
        }

        let intervalText = CardSchedule.previewLabel(for: rating, previous: previous)

        return Button {
            if rating == .again {
                Haptics.warning()
                againCount += 1
                // Re-insert the missed card a few cards later in this session for real retention!
                let insertPos = min(queue.count, currentIndex + 3)
                queue.insert(item, at: insertPos)
            } else {
                Haptics.light()
            }
            store.rateCard(item.id, as: rating)
            reviewedInSession += 1
            withAnimation(.easeInOut(duration: 0.2)) {
                isFlipped = false
                currentIndex += 1
            }
        } label: {
            VStack(spacing: 3) {
                Text(rating.title)
                    .font(.caption.weight(.bold))
                Text(intervalText)
                    .font(.caption2.weight(.medium))
                    .opacity(0.85)
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(tint)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(color.opacity(0.35), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var sessionCompleteView: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 54))
                .foregroundStyle(Theme.emerald)
            Text("Runde abgeschlossen!")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text("\(reviewedInSession) Karten bewertet · Tagesziel: \(store.progress.reviewsToday())/\(store.progress.dailyCardGoal)")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            if againCount > 0 {
                Text("\(againCount) unsichere Karte(n) wurden direkt wiederholt und eng getaktet.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            Button {
                Haptics.success()
                dismiss()
            } label: {
                Text("Zurück zur Übersicht")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.primary)
            .padding(.top, 8)
            Spacer()
        }
        .padding(24)
        .onAppear {
            Haptics.success()
        }
    }
}
