import SwiftUI

struct CurriculumView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @State private var searchText = ""
    @State private var expandedPhases: Set<String> = ["phase-1"]

    private var filteredPhases: [Phase] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return bundle.phases }
        return bundle.phases.compactMap { phase in
            let matchesPhase = phase.title.lowercased().contains(query) || phase.subtitle.lowercased().contains(query)
            if matchesPhase { return phase }
            let matchingLessons = phase.lessons.filter { lesson in
                lesson.title.lowercased().contains(query)
                    || lesson.subtitle.lowercased().contains(query)
                    || lesson.category.lowercased().contains(query)
            }
            guard !matchingLessons.isEmpty else { return nil }
            return Phase(
                id: phase.id,
                number: phase.number,
                title: phase.title,
                subtitle: phase.subtitle,
                months: phase.months,
                icon: phase.icon,
                accent: phase.accent,
                goal: phase.goal,
                lessons: matchingLessons
            )
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryBanner

                if filteredPhases.isEmpty {
                    EmptyStateBox(
                        icon: "magnifyingglass",
                        title: "Keine Treffer",
                        message: "Versuche einen anderen Suchbegriff wie „EKG“, „Sepsis“, „Anämie“ oder „Antibiotika“."
                    )
                } else {
                    ForEach(filteredPhases) { phase in
                        phaseCard(phase)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Theme.canvas)
        .navigationTitle("Lehrplan")
        .searchable(text: $searchText, prompt: "Thema, EKG, Labor, Medikament suchen...")
        .onAppear {
            if let next = store.progress.nextRecommendedLesson(in: bundle),
               let nextPhase = bundle.phase(for: next.id) {
                expandedPhases.insert(nextPhase.id)
            }
        }
    }

    private var summaryBanner: some View {
        let completed = store.progress.completedLessonIDs.count
        let total = bundle.allLessonSummaries.count
        return HStack(spacing: 14) {
            ZStack {
                CircularProgressRing(
                    progress: Double(completed) / Double(max(1, total)),
                    lineWidth: 5,
                    color: Theme.primary
                )
                .frame(width: 46, height: 46)
                Text("\(completed)")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Kompletter 6-Monats-Lehrplan")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("\(completed) von \(total) Lektionen abgeschlossen · Alle Themen sofort verfügbar")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
        }
        .clinicalCard(padding: 15)
    }

    private func phaseCard(_ phase: Phase) -> some View {
        let isExpanded = !searchText.isEmpty || expandedPhases.contains(phase.id)
        let color = Theme.accent(named: phase.accent)
        let tint = Theme.accentTint(named: phase.accent)
        let completedCount = store.progress.completedCount(in: phase)
        let ratio = store.progress.phaseProgress(for: phase)

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                Haptics.light()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                    if expandedPhases.contains(phase.id) {
                        expandedPhases.remove(phase.id)
                    } else {
                        expandedPhases.insert(phase.id)
                    }
                }
            } label: {
                HStack(spacing: 13) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(tint)
                            .frame(width: 46, height: 46)
                        Image(systemName: phase.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(color)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text("PHASE \(phase.number) · \(phase.months.uppercased())")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(color)
                            Spacer()
                            Text("\(completedCount)/\(phase.lessons.count)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(completedCount == phase.lessons.count ? Theme.emerald : Theme.textSecondary)
                        }
                        Text(phase.title)
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(phase.subtitle)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.textMuted)
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Subtle progress bar under header
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Theme.border.opacity(0.45))
                    Rectangle()
                        .fill(color)
                        .frame(width: geo.size.width * ratio)
                }
            }
            .frame(height: 3)

            if isExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    Text(phase.goal)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.surfaceElevated)

                    ForEach(Array(phase.lessons.enumerated()), id: \.element.id) { index, lesson in
                        Divider()
                            .overlay(Theme.border.opacity(0.6))
                        NavigationLink(value: lesson.id) {
                            lessonRow(lesson, accentColor: color, index: index + 1)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Theme.border.opacity(0.85), lineWidth: 1)
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func lessonRow(_ summary: LessonSummary, accentColor: Color, index: Int) -> some View {
        let isDone = store.progress.completedLessonIDs.contains(summary.id)
        let cardCount = bundle.lessonsByID[summary.id]?.cards.count ?? 0
        let quizScore = store.progress.quizBestScores[summary.id]
        let totalQuestions = bundle.lessonsByID[summary.id]?.questions.count ?? 0

        return HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(isDone ? Theme.emerald : accentColor.opacity(0.12))
                    .frame(width: 28, height: 28)
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                } else {
                    Text("\(index)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(accentColor)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(summary.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(summary.subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)

                HStack(spacing: 10) {
                    Label("\(summary.minutes) Min.", systemImage: "clock")
                    Label("\(cardCount) Karten", systemImage: "rectangle.stack")
                    if let quizScore, totalQuestions > 0 {
                        Label("Quiz \(quizScore)/\(totalQuestions)", systemImage: "checkmark.seal")
                            .foregroundStyle(quizScore == totalQuestions ? Theme.emerald : Theme.amber)
                    }
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(Theme.textMuted)
                .padding(.top, 2)
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textMuted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}
