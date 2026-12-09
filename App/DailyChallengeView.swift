import SwiftUI

struct DailyChallengeSessionConfig: Identifiable {
    let id = UUID()
    let pack: DailyChallengePack
}

// MARK: - 90-Second Daily Clinical Challenge (1 EKG + 1 BGA/Labor + 1 Red-Flag Quiz)

struct DailyChallengeSessionView: View {
    @ObservedObject var store: StudyStore
    let pack: DailyChallengePack
    @Environment(\.dismiss) private var dismiss

    @State private var session = DailyChallengeSession()

    private var step: Int { session.step }
    private var chosenOption: Int? { session.chosenOption }
    private var correctCount: Int { session.correctCount }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if step < 3 {
                        VStack(spacing: 8) {
                            HStack {
                                CategoryPill(
                                    text: step == 0 ? "1/3 · BLINDES EKG" : (step == 1 ? "2/3 · BGA / LABOR" : "3/3 · KLINIK-FRAGE"),
                                    color: step == 0 ? Theme.crimson : (step == 1 ? Theme.cobalt : Theme.violet),
                                    tint: step == 0 ? Theme.crimsonTint : (step == 1 ? Theme.cobaltTint : Theme.violetTint)
                                )
                                Spacer()
                                Text("90-Sek.-Check")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            ProgressView(value: Double(step + 1), total: 3.0)
                                .tint(Theme.primary)
                        }
                        .id("daily-top")

                        if step == 0 {
                            drillStepView(drill: pack.ecgDrill)
                        } else if step == 1 {
                            drillStepView(drill: pack.labOrBGADrill)
                        } else {
                            quizStepView(lessonTitle: pack.quizLessonTitle, question: pack.quizQuestion)
                        }

                        if chosenOption != nil {
                            Button {
                                guard chosenOption != nil, step < 3 else { return }
                                Haptics.light()
                                withAnimation {
                                    if session.advance() {
                                        store.markDailyChallengeCompleted(for: pack.dayKey)
                                    }
                                }
                            } label: {
                                Text(step == 2 ? "Tages-Challenge abschließen" : "Weiter (\(step + 2)/3)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.primary)
                        }
                    } else {
                        summaryCard
                    }
                }
                .padding(18)
            }
            .background(Theme.canvas)
            .onChange(of: step) { _ in
                withAnimation { proxy.scrollTo("daily-top", anchor: .top) }
            }
        }
        .navigationTitle("Tages-Challenge")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Beenden") { dismiss() }
            }
        }
    }

    @ViewBuilder
    private func drillStepView(drill: DiagnosticDrill) -> some View {
        let isAnswered = chosenOption != nil

        VStack(alignment: .leading, spacing: 8) {
            Label("Klinischer Kontext", systemImage: "person.text.rectangle")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.primary)
            Text(drill.clinicalContext)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .clinicalCard(padding: 15)

        if drill.modality == .ecg, let key = drill.ecgPreset, let preset = ECGPreset(rawValue: key) {
            ECGStripView(
                preset: preset,
                title: drill.ecgLeadHint ?? "12-Kanal-EKG · 25 mm/s",
                showLabelBadge: isAnswered,
                enableCaliper: true
            )
            .id("daily-ecg-\(drill.id)")
        } else if let items = drill.labItems {
            LabPanelView(
                title: drill.modality == .bga ? "BGA-Ausdruck (blind)" : "Laborbefund (blind)",
                items: items
            )
        }

        VStack(alignment: .leading, spacing: 10) {
            Text(drill.question)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            ForEach(drill.options.indices, id: \.self) { idx in
                optionRow(text: drill.options[idx], index: idx, correctIndex: drill.correctIndex) {
                    let expectedStep = drill.modality == .ecg ? 0 : 1
                    guard session.answer(idx, correctIndex: drill.correctIndex, at: expectedStep) else { return }
                    let right = idx == drill.correctIndex
                    if right {
                        Haptics.success()
                    } else {
                        Haptics.error()
                    }
                    store.recordDrillResult(drillID: drill.id, isCorrect: right)
                }
            }
        }
        .clinicalCard(padding: 15)

        if let chosen = chosenOption {
            let right = chosen == drill.correctIndex
            VStack(alignment: .leading, spacing: 8) {
                Label(right ? "Treffer · \(drill.diagnosisTitle)" : "Auflösung · \(drill.diagnosisTitle)", systemImage: right ? "checkmark.seal.fill" : "info.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(right ? Theme.emerald : Theme.amber)
                ForEach(drill.keyFindings, id: \.self) { clue in
                    Text("• \(clue)")
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                }
                Text(drill.immediateAction)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.cobalt)
                    .padding(.top, 2)
            }
            .clinicalCard(padding: 15)
        }
    }

    @ViewBuilder
    private func quizStepView(lessonTitle: String, question: QuizQuestion) -> some View {
        QuizQuestionCard(
            number: 3,
            question: question,
            selectedOption: chosenOption
        ) { picked in
            guard session.answer(picked, correctIndex: question.correctIndex, at: 2) else { return }
            if picked == question.correctIndex {
                Haptics.success()
            } else {
                Haptics.error()
            }
        }
    }

    private func optionRow(text: String, index: Int, correctIndex: Int, action: @escaping () -> Void) -> some View {
        let isAnswered = chosenOption != nil
        let isCorrect = index == correctIndex
        let isPicked = index == chosenOption

        let bg: Color
        let border: Color
        let icon: String
        let iconColor: Color

        if !isAnswered {
            bg = Theme.surfaceElevated
            border = Theme.border
            icon = "circle"
            iconColor = Theme.textMuted
        } else if isCorrect {
            bg = Theme.emeraldTint
            border = Theme.emerald
            icon = "checkmark.circle.fill"
            iconColor = Theme.emerald
        } else if isPicked {
            bg = Theme.crimsonTint
            border = Theme.crimson
            icon = "xmark.circle.fill"
            iconColor = Theme.crimson
        } else {
            bg = Theme.surfaceElevated.opacity(0.5)
            border = Theme.border.opacity(0.5)
            icon = "circle"
            iconColor = Theme.textMuted.opacity(0.45)
        }

        return Button(action: action) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(iconColor)
                    .padding(.top, 1)
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(bg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(border, lineWidth: (isCorrect && isAnswered) || isPicked ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isAnswered)
    }

    private var summaryCard: some View {
        VStack(spacing: 16) {
            Image(systemName: correctCount == 3 ? "flame.fill" : "checkmark.seal.fill")
                .font(.system(size: 50))
                .foregroundStyle(correctCount == 3 ? Theme.orange : Theme.emerald)
            Text("Tages-Challenge erledigt!")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text("\(correctCount) von 3 Punkten · Deine 4-Wochen-Heatmap & Serie wurden aktualisiert.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                Haptics.success()
                dismiss()
            } label: {
                Text("Zurück zu Heute")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.primary)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .clinicalCard(padding: 26)
        .onAppear { Haptics.success() }
    }
}
