import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct LessonView: View {
    @ObservedObject var model: StudyModel
    let reference: LessonReference
    let lesson: Lesson
    let onReview: ([LessonCard]) -> Void
    @AppStorage("project-chat-url") private var storedChatURL = ""
    @Environment(\.openURL) private var openURL
    @State private var responses: [String: Int] = [:]
    @State private var showsCopied = false

    private var isComplete: Bool {
        model.progress.completedLessonIDs.contains(reference.id)
    }

    private var nextLesson: LessonReference? {
        model.curriculum?.lessons.drop(while: { $0.id != reference.id }).dropFirst().first(where: { model.curriculum?.content[$0.id] != nil })
    }

    @State private var step = 0
    @State private var recalled = Set<String>()
    @State private var workAnswers: [String: String] = [:]

    private var currentQuestions: [Question] {
        lesson.questions.filter { ($0.afterSection ?? lesson.sections.count - 1) == step }
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if lesson.sections.indices.contains(step) {
                        HStack {
                            Text("Abschnitt \(step + 1) von \(lesson.sections.count)")
                            Spacer()
                            if let minutes = reference.minutes { Text("Lektion · \(minutes) Min.") }
                        }
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        ProgressView(value: Double(step + 1), total: Double(lesson.sections.count))
                        let section = lesson.sections[step]
                        LessonSectionView(section: section,
                                          bundledSections: model.bundledContent[lesson.id]?.sections ?? [],
                                          compact: true)
                            .id("section-\(step)")
                        if let card = lesson.cards.first(where: { $0.id == section.recallCardID }) {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Aus dem Kopf", systemImage: "text.bubble").foregroundStyle(StudyColor.accent)
                                Text(card.prompt).font(.headline)
                                if recalled.contains(card.id) {
                                    Text(card.answer)
                                } else {
                                    Button("Mit der Antwort abgleichen") { recalled.insert(card.id) }
                                        .buttonStyle(.bordered)
                                }
                            }.studyPanel()
                        }
                        ForEach(currentQuestions) { q in
                            if let work = q.worksheet {
                                WorksheetView(work: work, answered: workAnswers[q.id]) { workAnswers[q.id] = $0 }
                                    .id(q.id)
                            } else {
                                questionPanel(q)
                            }
                        }
                        HStack {
                            if step > 0 {
                                Button("Zurück") { move(to: step - 1) }.buttonStyle(.bordered)
                            }
                            Spacer()
                            Button(step + 1 == lesson.sections.count ? "Zum Abschluss" : "Weiter") {
                                move(to: step + 1)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!currentQuestions.allSatisfy { responses[$0.id] != nil || workAnswers[$0.id] != nil })
                        }
                    } else {
                        completion
                        if let item = lesson.clinicalCase {
                            NavigationLink {
                                ClinicalCaseView(model: model, lessonID: lesson.id, item: item)
                            } label: {
                                Label(item.title, systemImage: "stethoscope")
                            }.buttonStyle(.bordered)
                        }
                        Button("Im Chat vertiefen", action: discussInChat).buttonStyle(.bordered)
                        Button("Lektion erneut üben") {
                            responses.removeAll()
                            workAnswers.removeAll()
                            recalled.removeAll()
                            move(to: 0)
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .id("lessonTop")
            }
            .onChange(of: step) { _ in reader.scrollTo("lessonTop", anchor: .top) }
        }
        .onAppear {
            if let saved = model.progress.sectionBookmarks?[reference.id], (0...lesson.sections.count).contains(saved) {
                step = saved
            }
        }
        .background(StudyColor.background)
        .navigationTitle(reference.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            NavigationLink {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(lesson.objective).font(.headline)
                        ForEach(lesson.sections.indices, id: \.self) { i in
                            LessonSectionView(section: lesson.sections[i], bundledSections: model.bundledContent[lesson.id]?.sections ?? [])
                        }
                        ForEach(lesson.sources.indices, id: \.self) { i in
                            Link(lesson.sources[i].title, destination: lesson.sources[i].url)
                        }
                    }.padding(20)
                }.navigationTitle("Nachschlagen")
            } label: {
                Image(systemName: "book").accessibilityLabel("Lektion und Quellen nachschlagen")
            }
        }
        .alert("Text kopiert", isPresented: $showsCopied) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Füge den Text in deinen Projektchat ein. Den direkten Link kannst du unter „Heute“ in den Einstellungen hinterlegen.")
        }
    }

    private func move(to index: Int) {
        step = index
        model.bookmark(index, for: reference.id)
    }

    private var completion: some View {
        VStack(alignment: .leading, spacing: 10) {
            if isComplete {
                Label("Lektion abgeschlossen", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(StudyColor.accent)
                    .font(.headline)
                if !lesson.cards.isEmpty {
                    Button("Karteikarten üben") {
                        onReview(lesson.cards.map { LessonCard(lessonID: reference.id, card: $0) })
                    }
                    .buttonStyle(.borderedProminent)
                }
                if let nextLesson {
                    if model.curriculum?.content[nextLesson.id] != nil {
                        NavigationLink(value: nextLesson.id) {
                            Label("Nächste Lektion", systemImage: "arrow.right")
                        }
                        .buttonStyle(.bordered)
                    } else {
                        Text("Nächste geplante Lektion · \(nextLesson.title)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                if !lesson.cards.isEmpty {
                    Text("Schließe die Lektion ab, um ihre Karten freizuschalten.")
                        .foregroundStyle(.secondary)
                }
                Button("Lektion abschließen") { model.complete(reference.id) }
                    .buttonStyle(.borderedProminent)
            }
        }
        .studyPanel()
    }

    private func questionPanel(_ question: Question) -> some View {
        let selected = responses[question.id]
        return VStack(alignment: .leading, spacing: 10) {
            Text(question.prompt).font(.headline)
            ForEach(question.options.indices, id: \.self) { index in
                Button {
                    responses[question.id] = index
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: answerIcon(index, selected: selected, correct: question.correctIndex))
                            .foregroundStyle(index == question.correctIndex && selected != nil ? StudyColor.accent : Color.secondary)
                            .accessibilityHidden(true)
                        Text(question.options[index])
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(10)
                    .background(StudyColor.background, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .disabled(selected != nil)
            }
            if let selected {
                Label(selected == question.correctIndex ? "Richtig" : "Eine andere Antwort passt besser",
                      systemImage: selected == question.correctIndex ? "checkmark.circle" : "info.circle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(StudyColor.accent)
                Text(question.explanation).font(.subheadline)
            }
        }
        .studyPanel()
    }

    private func answerIcon(_ index: Int, selected: Int?, correct: Int) -> String {
        guard let selected else { return "circle" }
        if index == correct { return "checkmark.circle.fill" }
        if index == selected { return "xmark.circle.fill" }
        return "circle"
    }

    private func discussInChat() {
        let answered = lesson.questions.compactMap { question -> String? in
            if let answer = workAnswers[question.id], let work = question.worksheet {
                return "Aufgabe: \(work.prompt)\nErgebnis: \(answer)"
            }
            guard let index = responses[question.id], question.options.indices.contains(index) else { return nil }
            return "Frage: \(question.prompt)\nMeine Antwort: \(question.options[index])"
        }
        let header = "Ich lerne für den Einstieg als Assistenzarzt. Meine Lektion heißt „\(reference.title)“. Lernziel: \(lesson.objective)"
        let request = "Vertiefe mit mir die Lektion und zeige mir bei Bedarf einen kurzen Übungsbefund. Stelle die Fragen einzeln und warte auf meine Antwort."
        UIPasteboard.general.string = ([header] + answered + [request]).joined(separator: "\n\n")

        if let url = SettingsView.projectChatURL(storedChatURL) {
            openURL(url) { accepted in
                if !accepted { showsCopied = true }
            }
        } else {
            showsCopied = true
        }
    }
}

struct WorksheetView: View {
    let work: Question.Worksheet
    let answered: String?
    let finish: (String) -> Void
    @State private var input = ""
    @State private var row: Int?
    @State private var missed = false
    @State private var ordered: [Int] = []
    @FocusState private var editing: Bool

    private var ready: Bool {
        if work.order != nil { return ordered.count == work.rows.count }
        if work.correctRow != nil { return row != nil }
        return !input.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(work.prompt).font(.headline)
            ForEach(work.rows.indices, id: \.self) { i in
                if work.order != nil {
                    let position = ordered.firstIndex(of: i)
                    Button {
                        ordered.append(i)
                        missed = false
                    } label: {
                        HStack {
                            Image(systemName: position.map { "\($0 + 1).circle.fill" } ?? "circle")
                            Text(work.rows[i]).frame(maxWidth: .infinity, alignment: .leading)
                        }.padding(.vertical, 5)
                    }
                    .buttonStyle(.bordered)
                    .disabled(position != nil || answered != nil)
                    .accessibilityValue(position.map { "Position \($0 + 1)" } ?? "offen")
                } else if work.correctRow != nil {
                    Button {
                        row = i
                        missed = false
                    } label: {
                        HStack {
                            Image(systemName: row == i ? "largecircle.fill.circle" : "circle")
                            Text(work.rows[i]).monospacedDigit()
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    }
                    .buttonStyle(.bordered)
                    .disabled(answered != nil)
                    .accessibilityAddTraits(row == i ? .isSelected : [])
                } else {
                    Text(work.rows[i]).monospacedDigit()
                }
            }
            if let answered {
                Text(answered).font(.subheadline.weight(.semibold))
                Text(work.explanation)
            } else {
                if work.order != nil && !ordered.isEmpty {
                    Button("Letzten Schritt zurücknehmen") { ordered.removeLast(); missed = false }
                }
                if let unit = work.unit {
                    HStack {
                        TextField("Dein Wert", text: $input)
                            .keyboardType(.decimalPad).textFieldStyle(.roundedBorder).focused($editing)
                            .accessibilityLabel("Dein Wert in \(unit)")
                        Text(unit)
                    }
                }
                Button("Prüfen") {
                    editing = false
                    if let order = work.order, order == ordered {
                        finish("Reihenfolge richtig")
                    } else if let target = work.correctRow, row == target {
                        finish("Richtig · " + work.rows[target])
                    } else if work.accepts(input) {
                        finish("Richtig · " + input + " " + (work.unit ?? ""))
                    } else {
                        missed = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!ready)
                if missed {
                    Label(work.hint, systemImage: "lightbulb")
                    Button("Lösungsweg ansehen") { finish("Lösung angesehen") }.buttonStyle(.bordered)
                }
            }
        }.studyPanel()
    }
}

struct SettingsView: View {
    @ObservedObject var model: StudyModel
    @AppStorage("project-chat-url") private var storedChatURL = ""
    @State private var draft = ""
    @State private var confirmsStarterContent = false
    @State private var showsContentImporter = false
    @State private var importResult: ImportResult?

    private struct ImportResult: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }

    var body: some View {
        Form {
            Section {
                Button {
                    showsContentImporter = true
                } label: {
                    Label("Inhalte importieren", systemImage: "square.and.arrow.down")
                }
                Button("Wochenplan und Kurspaket laden") { confirmsStarterContent = true }
            } header: {
                Text("Lerninhalte")
            } footer: {
                if model.showsContentLoadError {
                    Text("Die App zeigt den mitgelieferten Lernplan. Importiere die JSON-Datei erneut, um deine zusätzlichen Inhalte wiederherzustellen.")
                } else {
                    Text("Wähle eine JSON-Datei aus „Dateien“. Die importierten Inhalte sind anschließend offline verfügbar.")
                }
            }
            Section {
                TextField("Adresse des Projektchats", text: $draft)
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Chat-Link speichern") {
                    if let url = Self.projectChatURL(draft) {
                        storedChatURL = url.absoluteString
                        draft = storedChatURL
                    }
                }
                .disabled(Self.projectChatURL(draft) == nil || draft == storedChatURL)
                if !storedChatURL.isEmpty {
                    Button("Chat-Link entfernen", role: .destructive) {
                        storedChatURL = ""
                        draft = ""
                    }
                }
            } header: {
                Text("Projektchat")
            } footer: {
                Text("Kopiere die Adresszeile deines ChatGPT-Projektchats. „Im Chat vertiefen“ kopiert die Übungsdetails und öffnet diese Adresse.")
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { draft = storedChatURL }
        .confirmationDialog("Wochenplan und Kurspaket laden?", isPresented: $confirmsStarterContent, titleVisibility: .visible) {
            Button("Startpaket laden") {
                do {
                    let count = try model.installStarterContent()
                    importResult = ImportResult(title: "Startpaket geladen", message: "\(count) Lektionen sind verfügbar.")
                } catch {
                    importResult = ImportResult(title: "Import fehlgeschlagen", message: error.localizedDescription)
                }
            }
        } message: {
            Text("Der Kurs übernimmt die mitgelieferte Reihenfolge und ersetzt die enthaltenen Lektionen. Eigene zusätzliche Themen und dein Lernstand bleiben erhalten.")
        }
        .fileImporter(isPresented: $showsContentImporter, allowedContentTypes: [.json], onCompletion: importFile)
        .alert(item: $importResult) { result in
            Alert(
                title: Text(result.title),
                message: Text(result.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private func importFile(_ file: Result<URL, Error>) {
        do {
            let count = try model.importContent(from: file.get())
            let message: String
            switch count {
            case 0: message = "Der Lernplan wurde aktualisiert."
            case 1: message = "Eine Lektion wurde importiert."
            default: message = "\(count) Lektionen wurden importiert."
            }
            importResult = ImportResult(title: "Import abgeschlossen", message: message)
        } catch {
            importResult = ImportResult(title: "Import fehlgeschlagen", message: error.localizedDescription)
        }
    }

    static func projectChatURL(_ text: String) -> URL? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: cleaned),
              components.scheme == "https",
              components.host == "chatgpt.com",
              components.user == nil, components.password == nil,
              components.port == nil,
              components.path.split(separator: "/").dropLast().last == "c" else {
            return nil
        }
        return components.url
    }
}
