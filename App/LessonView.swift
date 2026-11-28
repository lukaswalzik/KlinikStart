import SwiftUI

struct LessonView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle
    let summary: LessonSummary
    let lesson: Lesson
    let onStartFlashcards: (String, [DeckCard]) -> Void

    enum LessonTab: String, CaseIterable {
        case briefing = "Briefing"
        case quiz = "Aktiv-Check"
        case cards = "Karten"
    }

    @State private var selectedTab: LessonTab = .briefing
    @State private var selectedAnswers: [String: Int] = [:]
    @State private var noteDraft: String = ""
    @State private var showNoteEditor: Bool = false

    private var isCompleted: Bool {
        store.progress.completedLessonIDs.contains(lesson.id)
    }

    private var lessonDeckCards: [DeckCard] {
        let phaseID = bundle.phase(for: lesson.id)?.id ?? ""
        return lesson.cards.map { card in
            DeckCard(lessonID: lesson.id, lessonTitle: lesson.title, phaseID: phaseID, card: card)
        }
    }

    private var answeredCount: Int {
        lesson.questions.filter { selectedAnswers[$0.id] != nil }.count
    }

    private var correctCount: Int {
        lesson.questions.filter { selectedAnswers[$0.id] == $0.correctIndex }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Ansicht", selection: $selectedTab) {
                Text("Briefing").tag(LessonTab.briefing)
                Text("Quiz (\(lesson.questions.count))").tag(LessonTab.quiz)
                Text("Karten (\(lesson.cards.count))").tag(LessonTab.cards)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Theme.canvas)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch selectedTab {
                    case .briefing:
                        briefingContent
                    case .quiz:
                        quizContent
                    case .cards:
                        cardsPreviewContent
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 36)
            }
            .background(Theme.canvas)
        }
        .navigationTitle(lesson.category)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            noteDraft = store.progress.lessonNotes[lesson.id] ?? ""
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        Haptics.light()
                        withAnimation { showNoteEditor.toggle() }
                    } label: {
                        Image(systemName: (store.progress.lessonNotes[lesson.id] ?? "").isEmpty ? "note.text.badge.plus" : "note.text")
                            .foregroundStyle((store.progress.lessonNotes[lesson.id] ?? "").isEmpty ? Theme.textSecondary : Theme.amber)
                            .accessibilityLabel("Eigene Notiz")
                    }
                    if isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.emerald)
                    }
                }
            }
        }
    }

    // MARK: - Tab 1: High-Yield Clinical Briefing

    private var briefingContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Hero Header Card
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    CategoryPill(text: summary.category, color: Theme.primary, tint: Theme.primaryTint)
                    CategoryPill(text: summary.difficulty, color: Theme.textSecondary, tint: Theme.surfaceElevated)
                    Spacer()
                    Label("\(lesson.minutes) Min.", systemImage: "clock")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                }

                Text(lesson.title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)

                Text(lesson.clinicalHook)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Divider()
                    .padding(.vertical, 2)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "target")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.primary)
                        .padding(.top, 2)
                    Text(lesson.objective)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .clinicalCard()

            // Red Flags Highlight Box
            if !lesson.redFlags.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Theme.crimson)
                        Text("Red Flags – Nicht übersehen!")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.crimson)
                    }
                    ForEach(lesson.redFlags, id: \.self) { flag in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(Theme.crimson)
                                .frame(width: 6, height: 6)
                                .padding(.top, 6)
                            Text(flag)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.crimsonTint)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Theme.crimson.opacity(0.32), lineWidth: 1)
                        )
                )
            }

            // Structured Clinical Sections
            ForEach(Array(lesson.sections.enumerated()), id: \.offset) { index, section in
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Theme.primary, in: Circle())
                        Text(section.title)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                    }

                    ForEach(Array(section.blocks.enumerated()), id: \.offset) { _, block in
                        ContentBlockView(block: block)
                    }
                }
                .clinicalCard()
            }

            // Key Takeaways Box
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Theme.primary)
                    Text("Auf einen Blick (Take-Home)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                ForEach(lesson.keyTakeaways, id: \.self) { item in
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.emerald)
                            .padding(.top, 3)
                        Text(item)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.primaryTint)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Theme.primary.opacity(0.28), lineWidth: 1)
                    )
            )

            // Personal Clinic Note / Haus-SOP Card
            personalNoteCard

            // Bottom Action Bar
            VStack(spacing: 10) {
                Button {
                    Haptics.medium()
                    withAnimation { selectedTab = .quiz }
                } label: {
                    HStack {
                        Image(systemName: "checklist")
                        Text("Weiter zum Aktiv-Check (\(lesson.questions.count) Fragen)")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.primary)

                if !isCompleted {
                    Button {
                        Haptics.success()
                        store.markLessonCompleted(lesson.id)
                    } label: {
                        Text("Als abgeschlossen markieren & Karten aktivieren")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.emerald)
                }
            }
        }
    }

    private var personalNoteCard: some View {
        let saved = store.progress.lessonNotes[lesson.id] ?? ""
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Eigene Notiz / Haus-SOP", systemImage: "note.text")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.amber)
                Spacer()
                Button(showNoteEditor ? "Fertig" : (saved.isEmpty ? "Hinzufügen" : "Bearbeiten")) {
                    if showNoteEditor {
                        store.setLessonNote(noteDraft, for: lesson.id)
                        Haptics.success()
                    } else {
                        noteDraft = saved
                        Haptics.light()
                    }
                    withAnimation { showNoteEditor.toggle() }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.primary)
            }

            if showNoteEditor {
                TextEditor(text: $noteDraft)
                    .frame(minHeight: 96)
                    .padding(8)
                    .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 1)
                    )
                    .font(.subheadline)
                    .onChange(of: noteDraft) { newVal in
                        store.setLessonNote(newVal, for: lesson.id)
                    }
                Text("Wird lokal auf deinem iPhone gespeichert und im Backup mitgesichert.")
                    .font(.caption2)
                    .foregroundStyle(Theme.textMuted)
            } else if !saved.isEmpty {
                Text(saved)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Hier kannst du dir Eselsbrücken, Oberarzt-Tipps oder hausinterne SOPs direkt zu dieser Lektion notieren.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .clinicalCard(padding: 15)
    }

    // MARK: - Tab 2: Interactive Clinical Quiz

    private var quizContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Klinischer Aktiv-Check")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Beantworte die Fragen wie im echten Dienst.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Text("\(answeredCount)/\(lesson.questions.count)")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(Theme.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.primaryTint, in: Capsule())
            }
            .clinicalCard(padding: 15)

            ForEach(Array(lesson.questions.enumerated()), id: \.element.id) { index, question in
                QuizQuestionCard(
                    number: index + 1,
                    question: question,
                    selectedOption: selectedAnswers[question.id]
                ) { chosen in
                    selectedAnswers[question.id] = chosen
                    if chosen == question.correctIndex {
                        Haptics.success()
                    } else {
                        Haptics.error()
                    }
                    if answeredCount == lesson.questions.count {
                        store.recordQuizScore(lessonID: lesson.id, score: correctCount)
                        store.markLessonCompleted(lesson.id)
                    }
                }
            }

            if answeredCount == lesson.questions.count {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: correctCount == lesson.questions.count ? "trophy.fill" : "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(correctCount == lesson.questions.count ? Theme.amber : Theme.emerald)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Aktiv-Check beendet: \(correctCount) von \(lesson.questions.count) richtig")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("Lektion abgeschlossen! Alle \(lesson.cards.count) Karteikarten sind jetzt in deiner täglichen Wiederholung.")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            onStartFlashcards(lesson.title, lessonDeckCards)
                        } label: {
                            Label("Karten jetzt üben", systemImage: "rectangle.stack.fill")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.primary)

                        if let next = bundle.nextLesson(after: lesson.id) {
                            NavigationLink(value: next.id) {
                                Label("Nächste", systemImage: "arrow.right")
                                    .font(.subheadline.weight(.bold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                .clinicalCard()
            }
        }
    }

    // MARK: - Tab 3: Flashcards Preview & Launch

    private var cardsPreviewContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(lesson.cards.count) High-Yield-Karteikarten")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Trainiere die wichtigsten Fakten, Normwerte und Red Flags dieser Lektion mit dem SM-2-Wiederholungsalgorithmus.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                Button {
                    onStartFlashcards(lesson.title, lessonDeckCards)
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Karten-Session starten")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.cobalt)
            }
            .clinicalCard()

            ForEach(Array(lesson.cards.enumerated()), id: \.element.id) { index, card in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("KARTE \(index + 1)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.textMuted)
                        Spacer()
                        CategoryPill(text: card.tag, color: Theme.primary, tint: Theme.primaryTint)
                    }
                    Text(card.front)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Divider()
                    Text(card.back)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .clinicalCard(padding: 15, cornerRadius: 16)
            }
        }
    }
}

// MARK: - Content Block Renderer

struct ContentBlockView: View {
    let block: ContentBlock

    var body: some View {
        switch block.type {
        case .text:
            VStack(alignment: .leading, spacing: 5) {
                if let title = block.title, !title.isEmpty {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                if let content = block.content {
                    Text(content)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textPrimary.opacity(0.92))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

        case .bullets:
            VStack(alignment: .leading, spacing: 8) {
                if let title = block.title, !title.isEmpty {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                ForEach(block.items ?? [], id: \.self) { item in
                    HStack(alignment: .top, spacing: 9) {
                        Circle()
                            .fill(Theme.primary)
                            .frame(width: 6, height: 6)
                            .padding(.top, 7)
                        Text(item)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary.opacity(0.92))
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

        case .table:
            if let columns = block.columns, let rows = block.rows {
                ClinicalTableView(title: block.title, columns: columns, rows: rows)
            }

        case .pearl:
            calloutBox(
                icon: "lightbulb.fill",
                title: block.title ?? "Klinik-Merksatz",
                content: block.content ?? "",
                color: Theme.amber,
                tint: Theme.amberTint
            )

        case .redFlag:
            calloutBox(
                icon: "exclamationmark.octagon.fill",
                title: block.title ?? "Red Flag",
                content: block.content ?? "",
                color: Theme.crimson,
                tint: Theme.crimsonTint
            )

        case .practice:
            calloutBox(
                icon: "stethoscope",
                title: block.title ?? "Im Dienst / Anordnung",
                content: block.content ?? "",
                color: Theme.cobalt,
                tint: Theme.cobaltTint
            )

        case .ecg:
            if let presetKey = block.ecgPreset, let preset = ECGPreset(rawValue: presetKey) {
                ECGStripView(preset: preset, title: block.title, caption: block.caption, enableCaliper: true)
            }

        case .lab:
            if let items = block.labItems {
                LabPanelView(title: block.title, items: items, caption: block.caption)
            }
        }
    }

    private func calloutBox(icon: String, title: String, content: String, color: Color, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(color)
            }
            Text(content)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(tint)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(color.opacity(0.28), lineWidth: 1)
                )
        )
    }
}

private struct ClinicalTableView: View {
    let title: String?
    let columns: [String]
    let rows: [[String]]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title, !title.isEmpty {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(columns.indices, id: \.self) { idx in
                        Text(columns[idx])
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Theme.primaryTint)

                ForEach(rows.indices, id: \.self) { rIdx in
                    Divider()
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(rows[rIdx].indices, id: \.self) { cIdx in
                            Text(rows[rIdx][cIdx])
                                .font(.caption)
                                .foregroundStyle(cIdx == 0 ? Theme.textPrimary : Theme.textSecondary)
                                .fontWeight(cIdx == 0 ? .semibold : .regular)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(rIdx % 2 == 0 ? Theme.surface : Theme.surfaceElevated)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
        }
    }
}

// MARK: - Reusable Clinical Quiz Question Card

struct QuizQuestionCard: View {
    let number: Int
    let question: QuizQuestion
    let selectedOption: Int?
    let onSelect: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("FRAGE \(number)")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.primary)

            Text(question.prompt)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            if let presetKey = question.ecgPreset, let preset = ECGPreset(rawValue: presetKey) {
                ECGStripView(preset: preset, title: "EKG zur Frage", showLabelBadge: selectedOption != nil)
            }

            if let items = question.labItems, !items.isEmpty {
                LabPanelView(title: "Laborbefund zur Frage", items: items)
            }

            VStack(spacing: 8) {
                ForEach(question.options.indices, id: \.self) { index in
                    optionRow(index: index)
                }
            }

            if let selectedOption {
                let isRight = selectedOption == question.correctIndex
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: isRight ? "checkmark.circle.fill" : "info.circle.fill")
                            .foregroundStyle(isRight ? Theme.emerald : Theme.amber)
                        Text(isRight ? "Richtig entschieden!" : "Klinische Auflösung")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(isRight ? Theme.emerald : Theme.amber)
                    }
                    Text(question.explanation)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isRight ? Theme.emeraldTint : Theme.amberTint)
                )
            }
        }
        .clinicalCard()
    }

    private func optionRow(index: Int) -> some View {
        let isAnswered = selectedOption != nil
        let isCorrect = index == question.correctIndex
        let isChosen = index == selectedOption

        let borderColor: Color
        let bgColor: Color
        let iconName: String
        let iconColor: Color

        if !isAnswered {
            borderColor = Theme.border
            bgColor = Theme.surfaceElevated
            iconName = "circle"
            iconColor = Theme.textMuted
        } else if isCorrect {
            borderColor = Theme.emerald
            bgColor = Theme.emeraldTint
            iconName = "checkmark.circle.fill"
            iconColor = Theme.emerald
        } else if isChosen {
            borderColor = Theme.crimson
            bgColor = Theme.crimsonTint
            iconName = "xmark.circle.fill"
            iconColor = Theme.crimson
        } else {
            borderColor = Theme.border.opacity(0.6)
            bgColor = Theme.surfaceElevated.opacity(0.55)
            iconName = "circle"
            iconColor = Theme.textMuted.opacity(0.5)
        }

        return Button {
            onSelect(index)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: iconName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(iconColor)
                    .padding(.top, 1)
                Text(question.options[index])
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(bgColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: isCorrect && isAnswered || isChosen ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isAnswered)
    }
}

// MARK: - 5-Minute Quick Quiz Sheet

struct QuickQuizSessionView: View {
    @ObservedObject var store: StudyStore
    let config: QuickQuizConfig
    @Environment(\.dismiss) private var dismiss

    @State private var currentIndex = 0
    @State private var answers: [String: Int] = [:]

    private var correctCount: Int {
        config.questions.filter { answers[$0.question.id] == $0.question.correctIndex }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if currentIndex < config.questions.count {
                    let entry = config.questions[currentIndex]

                    HStack {
                        CategoryPill(text: entry.lessonTitle, color: Theme.primary, tint: Theme.primaryTint)
                        Spacer()
                        Text("\(currentIndex + 1) / \(config.questions.count)")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(Theme.textSecondary)
                    }

                    ProgressView(value: Double(currentIndex + 1), total: Double(config.questions.count))
                        .tint(Theme.primary)

                    QuizQuestionCard(
                        number: currentIndex + 1,
                        question: entry.question,
                        selectedOption: answers[entry.question.id]
                    ) { chosen in
                        answers[entry.question.id] = chosen
                        if chosen == entry.question.correctIndex {
                            Haptics.success()
                        } else {
                            Haptics.error()
                        }
                    }

                    if answers[entry.question.id] != nil {
                        Button {
                            Haptics.light()
                            withAnimation { currentIndex += 1 }
                        } label: {
                            Text(currentIndex + 1 == config.questions.count ? "Auswertung anzeigen" : "Nächste Frage")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.primary)
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: correctCount >= 4 ? "trophy.fill" : "stethoscope")
                            .font(.system(size: 46))
                            .foregroundStyle(correctCount >= 4 ? Theme.amber : Theme.primary)
                        Text("\(correctCount) von \(config.questions.count) richtig")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(correctCount == config.questions.count
                             ? "Stark! Klinisch absolut souverän beantwortet."
                             : "Jede Frage schärft deinen Blick für den Dienstalltag.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)

                        Button("Fertig") { dismiss() }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .clinicalCard(padding: 28)
                }
            }
            .padding(18)
        }
        .background(Theme.canvas)
        .navigationTitle(config.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Schließen") { dismiss() }
            }
        }
    }
}
