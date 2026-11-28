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
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    upcomingReviews(at: context.date)
                }
                let drugs = curriculum.lessons.filter { curriculum.content[$0.id]?.topic == "pharmacology" }
                if !drugs.isEmpty {
                    NavigationLink {
                        List(drugs) { ref in
                            NavigationLink(ref.title, value: ref.id)
                        }
                        .navigationTitle("Pharmakologie")
                    } label: {
                        Label("Pharmakologie", systemImage: "pills").studyPanel()
                    }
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
            if let next = model.progress.nextLesson(in: curriculum) {
                Text(curriculum.level(for: next.id)?.title ?? "Lernpfad")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(StudyColor.heroSecondary)
                Text(next.title)
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                if let minutes = next.minutes {
                    Label("ca. \(minutes) Min.", systemImage: "clock")
                        .foregroundStyle(StudyColor.heroSecondary)
                }
                NavigationLink("Lektion öffnen", value: next.id)
                    .buttonStyle(.borderedProminent)
                    .tint(.white)
                    .foregroundStyle(StudyColor.hero)
            } else {
                Text("Alle verfügbaren Lektionen abgeschlossen")
                    .font(.title2.bold()).foregroundStyle(.white)
                Button("Zum Lernpfad", action: showPath)
                    .foregroundStyle(.white)
            }
            ProgressView(value: percentage)
                .tint(StudyColor.heroSecondary)
            Text("\(completed) von \(curriculum.lessons.count) Einheiten im Gesamtplan")
                .font(.footnote).foregroundStyle(StudyColor.heroSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(StudyColor.hero, in: RoundedRectangle(cornerRadius: 22))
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
                if curriculum.levels.contains(where: { $0.goal != nil }) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Deine Lernwoche").font(.headline)
                        Text("An drei Tagen neue Themen, an einem Tag einen Fall und an einem Tag Wiederholung. Plane jeweils 20–30 Minuten ein.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .studyPanel()
                }
                ForEach(curriculum.levels) { level in
                    levelPanel(level)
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

    private func levelPanel(_ level: Level) -> some View {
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
                        Text("Woche \(level.weeks)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(StudyColor.accent)
                        Text(level.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(level.lessons.isEmpty ? "Wiederholung und Puffer" : "\(completed)/\(level.lessons.count) abgeschlossen · \(level.lessons.filter { curriculum.content[$0.id] != nil }.count) verfügbar")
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
                if let goal = level.goal {
                    Text(goal).font(.subheadline)
                }
                if let practice = level.practice {
                    Label(practice, systemImage: "stethoscope")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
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

struct CasesView: View {
    @ObservedObject var model: StudyModel
    let curriculum: Curriculum

    private var available: [LessonReference] {
        curriculum.lessons.filter { curriculum.content[$0.id]?.clinicalCase != nil }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if available.isEmpty {
                    Text("Importiere ein Inhaltspaket mit einem Übungsfall.").studyPanel()
                }
                ForEach(available) { reference in
                    if let clinicalCase = curriculum.content[reference.id]?.clinicalCase {
                        NavigationLink {
                            ClinicalCaseView(model: model, lessonID: reference.id, item: clinicalCase)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Label(reference.title, systemImage: "book").font(.caption)
                                Text(clinicalCase.title).font(.title2.bold()).foregroundStyle(.primary)
                                if model.progress.completedCases?.contains(reference.id) == true {
                                    Label("Bearbeitet · erneut üben", systemImage: "checkmark.circle")
                                } else if model.progress.completedLessonIDs.contains(reference.id) {
                                    Text("Passend zu deiner abgeschlossenen Lektion")
                                }
                            }
                            .studyPanel()
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(StudyColor.background)
        .navigationTitle("Fälle")
    }
}

struct ClinicalCaseView: View {
    @ObservedObject var model: StudyModel
    let lessonID: String
    let item: Lesson.ClinicalCase
    @State private var stage = 0
    @State private var reply: Int?

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(item.title).font(.title.bold()).id("caseTop")
                    Text(item.opening)
                    if stage < item.findings.count {
                        let finding = item.findings[stage]
                        Text("Befund \(stage + 1) von \(item.findings.count)")
                            .font(.caption).foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 10) {
                            Text(finding.title).font(.headline)
                            Text(finding.text)
                        }.studyPanel()
                        if let checkpoint = finding.checkpoint { decision(checkpoint) }
                        Button(stage + 1 == item.findings.count ? "Zur Entscheidung" : "Nächsten Befund erheben") {
                            stage += 1
                            reply = nil
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(finding.checkpoint != nil && reply == nil)
                    } else {
                        ForEach(item.findings.indices, id: \.self) { index in
                            Text(item.findings[index].text).font(.subheadline)
                        }
                        decision(item.decision)
                        if reply != nil {
                            Label("Fall bearbeitet", systemImage: "checkmark.circle")
                            Button("Fall erneut üben") { stage = 0; reply = nil }
                                .buttonStyle(.bordered)
                        }
                    }
                }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: stage) { _ in reader.scrollTo("caseTop", anchor: .top) }
        }
        .background(StudyColor.background)
        .navigationTitle("Übungsfall")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func decision(_ question: Question) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(question.prompt).font(.headline)
            ForEach(question.options.indices, id: \.self) { index in
                Button(question.options[index]) {
                    reply = index
                    if stage == item.findings.count { model.finishCase(lessonID) }
                }.buttonStyle(.bordered).disabled(reply != nil)
            }
            if let reply {
                Text(reply == question.correctIndex ? "Richtig" : "Passende Antwort · " + question.options[question.correctIndex])
                    .font(.headline)
                Text(question.explanation)
            }
        }.studyPanel()
    }
}
