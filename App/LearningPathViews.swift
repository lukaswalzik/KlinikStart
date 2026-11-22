import SwiftUI

struct TodayView: View {
    @ObservedObject var model: StudyModel
    let curriculum: Curriculum
    let showPath: () -> Void
    let review: ([LessonCard]) -> Void

    private var completed: Int {
        model.progress.completedCount(in: curriculum.lessons)
    }

    private var percentage: Double {
        Double(completed) / Double(curriculum.lessons.count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                progressPanel
                lessonPanel
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    upcomingReviews(at: context.date)
                }
            }
            .padding(20)
        }
        .background(StudyColor.background)
        .navigationTitle("Heute")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink {
                    SettingsView(model: model)
                } label: {
                    Image(systemName: "gearshape")
                        .accessibilityLabel("Einstellungen")
                }
            }
        }
    }

    private var progressPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Dein Lernfortschritt")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(StudyColor.heroSecondary)
            Text(percentage, format: .percent.precision(.fractionLength(0...1)))
                .font(.system(.largeTitle, design: .rounded).bold())
                .foregroundStyle(.white)
            ProgressView(value: Double(completed), total: Double(curriculum.lessons.count))
                .tint(StudyColor.heroSecondary)
                .accessibilityLabel("Fortschritt im Gesamtplan")
            Text("\(completed) von \(curriculum.lessons.count) Einheiten abgeschlossen")
                .font(.footnote)
                .foregroundStyle(StudyColor.heroSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(StudyColor.hero, in: RoundedRectangle(cornerRadius: 22))
    }

    @ViewBuilder
    private var lessonPanel: some View {
        if let next = model.progress.nextLesson(in: curriculum) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Als Nächstes")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(StudyColor.accent)
                Text(next.title)
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                if let lesson = curriculum.content[next.id] {
                    Text(lesson.objective)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    NavigationLink(value: next.id) {
                        Label("Lektion öffnen", systemImage: "book")
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
                } else {
                    Text("Diese Einheit ist im Lernplan vorgesehen. Der Inhalt ist in dieser Version noch offen.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Lernpfad ansehen", action: showPath)
                        .buttonStyle(.bordered)
                }
            }
            .studyPanel()
        } else {
            Label("Lernpfad abgeschlossen", systemImage: "checkmark.circle.fill")
                .font(.headline)
                .studyPanel()
        }
    }

    private func upcomingReviews(at date: Date) -> some View {
        let due = model.progress.dueCards(in: curriculum, at: date)
        return VStack(alignment: .leading, spacing: 10) {
            Label("Karteikarten", systemImage: "rectangle.stack")
                .font(.headline)
            if due.isEmpty {
                Text(model.progress.unlockedCards(in: curriculum).isEmpty
                     ? "Schließe eine Lektion ab, um ihre Karten freizuschalten."
                     : "Aktuell ist keine Wiederholung fällig.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(due.count == 1 ? "1 Karte bereit" : "\(due.count) Karten bereit")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Jetzt üben") { review(due) }
                    .buttonStyle(.bordered)
            }
        }
        .studyPanel()
    }
}

struct PathView: View {
    @ObservedObject var model: StudyModel
    let curriculum: Curriculum
    @State private var expandedLevels = Set<String>()

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ForEach(Array(curriculum.levels.enumerated()), id: \.element.id) { index, level in
                    levelPanel(level, number: index + 1)
                }
            }
            .padding(20)
        }
        .background(StudyColor.background)
        .navigationTitle("Lernpfad")
        .onAppear {
            if expandedLevels.isEmpty,
               let next = model.progress.nextLesson(in: curriculum),
               let level = curriculum.level(for: next.id) {
                expandedLevels.insert(level.id)
            }
        }
    }

    private func levelPanel(_ level: Level, number: Int) -> some View {
        let completed = model.progress.completedCount(in: level.lessons)
        let isExpanded = expandedLevels.contains(level.id)
        return VStack(alignment: .leading, spacing: 12) {
            Button {
                if isExpanded {
                    expandedLevels.remove(level.id)
                } else {
                    expandedLevels.insert(level.id)
                }
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Level \(number) · Woche \(level.weeks)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(StudyColor.accent)
                        Text(level.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("\(completed) von \(level.lessons.count) abgeschlossen")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(isExpanded ? "Lektionen einklappen" : "Lektionen anzeigen")

            if isExpanded {
                ForEach(level.lessons) { reference in
                    Divider()
                    if curriculum.content[reference.id] != nil {
                        NavigationLink(value: reference.id) {
                            lessonRow(reference, isAvailable: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        lessonRow(reference, isAvailable: false)
                    }
                }
            }
        }
        .studyPanel()
    }

    private func lessonRow(_ reference: LessonReference, isAvailable: Bool) -> some View {
        let isComplete = model.progress.completedLessonIDs.contains(reference.id)
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: isComplete ? "checkmark.circle.fill" : isAvailable ? "circle" : "lock")
                .foregroundStyle(isAvailable ? StudyColor.accent : Color.secondary)
                .frame(width: 20)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(reference.title)
                    .foregroundStyle(isAvailable ? Color.primary : Color.secondary)
                if isComplete {
                    Text("Abgeschlossen").font(.caption).foregroundStyle(.secondary)
                } else if !isAvailable {
                    Text("Geplant").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if isAvailable {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .font(.subheadline)
        .padding(.vertical, 5)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
