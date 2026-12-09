import SwiftUI
import UniformTypeIdentifiers

struct ProgressBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @ObservedObject private var reminder = StudyReminderManager.shared

    @State private var reminderToggle: Bool = false
    @State private var reminderTimeDraft: Date = Date()

    @State private var apiKeyInput: String = ""
    @State private var testStatusMessage: String? = nil
    @State private var isTestingAPI = false

    @State private var showExporter = false
    @State private var showImporter = false
    @State private var showRestoreConfirm = false
    @State private var pendingBackup: StudyProgressBackup?
    @State private var backupDocument = ProgressBackupDocument()
    @State private var backupStatusMessage: String? = nil
    @State private var backupIsError = false

    @State private var showResetConfirm = false

    @AppStorage("mistral-model") private var selectedModel: String = MistralModel.small.rawValue

    private var backupFilename: String {
        "KlinikStart-Backup-\(StudyProgress.dayKey(for: Date()))"
    }

    var body: some View {
        Form {
            Section {
                DatePicker(
                    "Geplanter Klinikstart",
                    selection: Binding(
                        get: { store.progress.residencyStartDate ?? Calendar.current.date(byAdding: .day, value: 180, to: Date()) ?? Date() },
                        set: { store.setResidencyStartDate($0) }
                    ),
                    displayedComponents: .date
                )

                Stepper(value: Binding(
                    get: { store.progress.dailyCardGoal },
                    set: { store.setDailyCardGoal($0) }
                ), in: 5...60, step: 5) {
                    HStack {
                        Text("Tagesziel Karten")
                        Spacer()
                        Text("\(store.progress.dailyCardGoal) / Tag")
                            .foregroundStyle(Theme.primary)
                            .fontWeight(.semibold)
                    }
                }
            } header: {
                Text("Lernplan")
            } footer: {
                Text("Der Countdown auf dem Heute-Bildschirm richtet sich nach deinem Zieltermin.")
            }

            Section {
                Toggle("Tägliche Lern-Erinnerung", isOn: $reminderToggle)
                    .tint(Theme.primary)
                    .onChange(of: reminderToggle) { enabled in
                        Task {
                            await reminder.setEnabled(enabled)
                            reminderToggle = reminder.isEnabled
                        }
                    }

                if reminderToggle {
                    DatePicker(
                        "Uhrzeit",
                        selection: $reminderTimeDraft,
                        displayedComponents: .hourAndMinute
                    )
                    .onChange(of: reminderTimeDraft) { newTime in
                        Task { await reminder.updateTime(newTime) }
                    }
                }

                if let note = reminder.statusNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(note.contains("deaktiviert") && reminderToggle ? Theme.crimson : Theme.textSecondary)
                }
            } header: {
                Text("Erinnerung")
            } footer: {
                Text("Rein lokale iOS-Mitteilung ohne Server – ideal, um über 6 Monate jeden Tag 15 Minuten dranzubleiben.")
            }

            Section {
                Button {
                    prepareExport()
                } label: {
                    Label("Lernstand als Backup exportieren", systemImage: "square.and.arrow.up")
                }

                Button {
                    showImporter = true
                } label: {
                    Label("Backup wiederherstellen (Import)", systemImage: "square.and.arrow.down")
                }

                if let msg = backupStatusMessage {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(backupIsError ? Theme.crimson : Theme.emerald)
                }
            } header: {
                Text("Lernstand-Backup")
            } footer: {
                Text("Sichert Lektionen, SM-2-Kartenintervalle, Befund-Trainer, Dienstfälle, Streak und eigene Notizen als JSON-Datei (z. B. in iCloud Drive oder Dateien).")
            }

            Section {
                SecureField("Mistral API-Key (optional)", text: $apiKeyInput)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)

                Picker("Mistral-Modell", selection: $selectedModel) {
                    ForEach(MistralModel.allCases) { model in
                        Text(model.label).tag(model.rawValue)
                    }
                }

                HStack {
                    Button("Key speichern") {
                        KeychainStore.saveAPIKey(apiKeyInput)
                        Haptics.success()
                        testStatusMessage = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? "API-Key entfernt."
                            : "Sicher in der iOS-Keychain gespeichert."
                    }

                    Spacer()

                    Button {
                        Task { await runConnectionTest() }
                    } label: {
                        if isTestingAPI {
                            ProgressView()
                        } else {
                            Text("Verbindung testen")
                        }
                    }
                    .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isTestingAPI)
                }

                if let status = testStatusMessage {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(status.contains("Fehler") ? Theme.crimson : Theme.emerald)
                }
            } header: {
                Text("Mistral KI-Falltrainer")
            } footer: {
                Text("Optional für interaktive KI-Fallbeispiele im Tab „Klinik“. Ohne Key funktioniert das gesamte Curriculum komplett offline.")
            }

            Section("Dein Lernstand") {
                LabeledContent("Abgeschlossene Lektionen", value: "\(store.progress.completedLessonIDs.count) / \(bundle.allLessonSummaries.count)")
                LabeledContent("Befund-Trainer erkannt", value: "\(store.progress.solvedDrillIDs.count) / \(bundle.drills.count)")
                if let acc = store.progress.drillAccuracyPercent {
                    LabeledContent("Befund-Trefferquote", value: "\(acc) %")
                }
                LabeledContent("Nachtdienst-Pager gelöst", value: "\(store.progress.completedPagerIDs.count) / \(bundle.pagerScenarios.count)")
                LabeledContent("Gelöste Dienstfälle", value: "\(store.progress.completedCaseIDs.count) / \(bundle.cases.count)")
                LabeledContent("Sicher gelernte Karten", value: "\(store.progress.masteredCardCount(in: bundle)) / \(bundle.allDeckCards.count)")
                LabeledContent("Eigene Lektionsnotizen", value: "\(store.progress.lessonNotes.count)")
                LabeledContent("Aktuelle Lernserie", value: "\(store.progress.currentStreak()) Tage")
            }

            Section {
                Button(role: .destructive) {
                    showResetConfirm = true
                } label: {
                    Label("Lernfortschritt zurücksetzen", systemImage: "arrow.counterclockwise")
                }
            } footer: {
                Text("KlinikStart 2.4 · Entwickelt für den sicheren Start in die Klinik. Hinweis: Lern- und Auffrischungstool, ersetzt im Akutfall keine ärztliche Leitlinie oder Rücksprache.")
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            reminderToggle = reminder.isEnabled
            reminderTimeDraft = reminder.reminderTime
            apiKeyInput = KeychainStore.loadAPIKey()
        }
        .fileExporter(
            isPresented: $showExporter,
            document: backupDocument,
            contentType: .json,
            defaultFilename: backupFilename
        ) { result in
            switch result {
            case .success:
                backupIsError = false
                backupStatusMessage = "Backup erfolgreich gespeichert."
                Haptics.success()
            case .failure(let error):
                backupIsError = true
                backupStatusMessage = "Export abgebrochen: \(error.localizedDescription)"
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json]
        ) { result in
            handleImport(result)
        }
        .alert("Lernstand ersetzen?", isPresented: $showRestoreConfirm, presenting: pendingBackup) { backup in
            Button("Ersetzen", role: .destructive) {
                store.restoreProgress(backup)
                pendingBackup = nil
                backupIsError = false
                backupStatusMessage = "Backup wiederhergestellt."
                Haptics.success()
            }
            Button("Abbrechen", role: .cancel) { pendingBackup = nil }
        } message: { backup in
            let progress = backup.progress
            Text("Das Backup enthält \(progress.completedLessonIDs.count) abgeschlossene Lektionen, \(progress.schedules.count) Kartenintervalle und \(progress.lessonNotes.count) Notizen. Es ersetzt deinen aktuellen Lernstand vollständig.")
        }
        .confirmationDialog("Gesamten Lernfortschritt wirklich löschen?", isPresented: $showResetConfirm, titleVisibility: .visible) {
            Button("Alles zurücksetzen", role: .destructive) {
                Haptics.warning()
                store.resetProgress()
            }
            Button("Abbrechen", role: .cancel) {}
        }
    }

    private func prepareExport() {
        do {
            let data = try store.exportProgressData()
            backupDocument = ProgressBackupDocument(data: data)
            showExporter = true
        } catch {
            backupIsError = true
            backupStatusMessage = "Backup konnte nicht erstellt werden."
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                pendingBackup = try JSONDecoder().decode(StudyProgressBackup.self, from: data)
                backupStatusMessage = nil
                showRestoreConfirm = true
            } catch {
                backupIsError = true
                backupStatusMessage = "Ungültige Backup-Datei: \(error.localizedDescription)"
                Haptics.error()
            }
        case .failure(let error):
            backupIsError = true
            backupStatusMessage = "Import fehlgeschlagen: \(error.localizedDescription)"
        }
    }

    private func runConnectionTest() async {
        isTestingAPI = true
        defer { isTestingAPI = false }
        let model = MistralModel(rawValue: selectedModel) ?? .small
        let simulator = MistralCaseSimulator()
        do {
            let msg = try await simulator.testConnection(apiKey: apiKeyInput, model: model)
            KeychainStore.saveAPIKey(apiKeyInput)
            testStatusMessage = msg
            Haptics.success()
        } catch {
            testStatusMessage = "Fehler: \(error.localizedDescription)"
            Haptics.error()
        }
    }
}
