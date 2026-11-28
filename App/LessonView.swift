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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                introduction
                ForEach(lesson.sections.indices, id: \.self) { index in
                    LessonSectionView(
                        section: lesson.sections[index],
                        bundledSections: model.bundledContent[lesson.id]?.sections ?? []
                    )
                }
                if !lesson.questions.isEmpty {
                    practice
                }
                completion
                if !lesson.sources.isEmpty {
                    DisclosureGroup("Quellen") {
                        ForEach(lesson.sources.indices, id: \.self) { index in
                            let source = lesson.sources[index]
                            Link(source.title, destination: source.url)
                                .padding(.top, 8)
                        }
                    }
                    .studyPanel()
                }
            }
            .padding(20)
        }
        .background(StudyColor.background)
        .navigationTitle(reference.title)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Text kopiert", isPresented: $showsCopied) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Füge den Text in deinen Projektchat ein. Den direkten Link kannst du unter „Heute“ in den Einstellungen hinterlegen.")
        }
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let minutes = reference.minutes {
                Label("ca. \(minutes) Min.", systemImage: "clock")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(reference.title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(lesson.objective)
                .foregroundStyle(.secondary)
        }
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

    private var practice: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Übungsfragen")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)

            ForEach(lesson.questions) { question in
                questionPanel(question)
            }

            Button {
                discussInChat()
            } label: {
                Label("Im Chat vertiefen", systemImage: "arrow.up.right")
            }
            .buttonStyle(.bordered)
        }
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
