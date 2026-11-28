import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @State private var targetDate: Date = Date()
    @State private var dailyGoal: Int = 15
    @State private var apiKeyInput: String = ""
    @State private var testStatusMessage: String? = nil
    @State private var isTestingAPI = false
    @State private var showResetConfirm = false

    @AppStorage("mistral-model") private var selectedModel: String = MistralModel.small.rawValue

    var body: some View {
        Form {
            Section {
                DatePicker(
                    "Geplanter Klinikstart",
                    selection: $targetDate,
                    displayedComponents: .date
                )
                .onChange(of: targetDate) { newDate in
                    store.setResidencyStartDate(newDate)
                }

                Stepper(value: $dailyGoal, in: 5...60, step: 5) {
                    HStack {
                        Text("Tagesziel Karten")
                        Spacer()
                        Text("\(dailyGoal) / Tag")
                            .foregroundStyle(Theme.primary)
                            .fontWeight(.semibold)
                    }
                }
                .onChange(of: dailyGoal) { newGoal in
                    store.setDailyCardGoal(newGoal)
                }
            } header: {
                Text("Lernplan")
            } footer: {
                Text("Der Countdown auf dem Heute-Bildschirm richtet sich nach deinem Zieltermin.")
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
                LabeledContent("Gelöste Dienstfälle", value: "\(store.progress.completedCaseIDs.count) / \(bundle.cases.count)")
                LabeledContent("Sicher gelernte Karten", value: "\(store.progress.masteredCardCount(in: bundle)) / \(bundle.allDeckCards.count)")
                LabeledContent("Aktuelle Lernserie", value: "\(store.progress.currentStreak()) Tage")
            }

            Section {
                Button(role: .destructive) {
                    showResetConfirm = true
                } label: {
                    Label("Lernfortschritt zurücksetzen", systemImage: "arrow.counterclockwise")
                }
            } footer: {
                Text("Assistenzarzt Lernen 2.1 · Entwickelt für den sicheren Start in die Klinik. Hinweis: Lern- und Auffrischungstool, ersetzt im Akutfall keine ärztliche Leitlinie oder Rücksprache.")
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            targetDate = store.progress.residencyStartDate ?? Calendar.current.date(byAdding: .day, value: 180, to: Date()) ?? Date()
            dailyGoal = store.progress.dailyCardGoal
            apiKeyInput = KeychainStore.loadAPIKey()
        }
        .confirmationDialog("Gesamten Lernfortschritt wirklich löschen?", isPresented: $showResetConfirm, titleVisibility: .visible) {
            Button("Alles zurücksetzen", role: .destructive) {
                Haptics.warning()
                store.resetProgress()
            }
            Button("Abbrechen", role: .cancel) {}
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
