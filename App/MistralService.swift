import Foundation
import Security

// MARK: - Secure Keychain Storage for Mistral API Key

enum KeychainStore {
    private static let service = "de.assistenzarztlernen.mistral"
    private static let account = "api-key"

    static func saveAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        deleteAPIKey()
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func loadAPIKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return ""
        }
        return value
    }

    static func deleteAPIKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Mistral Clinical Case Simulator Service

enum MistralModel: String, CaseIterable, Identifiable {
    case small = "mistral-small-latest"
    case medium = "mistral-medium-latest"
    case large = "mistral-large-latest"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .small: return "Mistral Small (schnell & günstig)"
        case .medium: return "Mistral Medium (ausgewogen)"
        case .large: return "Mistral Large (maximale Tiefe)"
        }
    }
}

enum ClinicalSettingPreset: String, CaseIterable, Identifiable {
    case zna = "Zentrale Notaufnahme"
    case nightshift = "Nachtdienst Innere Station"
    case ecgLab = "EKG- & Labor-Konsil"
    case surgery = "Chirurgische Ambulanz"
    case neuro = "Neurologischer Notfall"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .zna: return "cross.case.fill"
        case .nightshift: return "moon.stars.fill"
        case .ecgLab: return "waveform.path.ecg"
        case .surgery: return "bandage.fill"
        case .neuro: return "brain.head.profile"
        }
    }
}

struct ChatTurn: Identifiable, Equatable {
    enum Role: String {
        case system
        case user
        case assistant
    }

    let id = UUID()
    let role: Role
    let text: String
    let timestamp = Date()
}

enum MistralError: Error, LocalizedError {
    case missingAPIKey
    case invalidResponse
    case apiError(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Kein Mistral API-Key hinterlegt. Du kannst deinen Key in den Einstellungen hinzufügen."
        case .invalidResponse:
            return "Unerwartete Antwort von der Mistral-API."
        case .apiError(let code, let msg):
            return "Mistral-API Fehler (\(code)): \(msg)"
        }
    }
}

@MainActor
final class MistralCaseSimulator: ObservableObject {
    @Published var messages: [ChatTurn] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var selectedSetting: ClinicalSettingPreset = .zna
    @Published var activeCaseStarted = false

    private let endpoint = URL(string: "https://api.mistral.ai/v1/chat/completions")!

    var hasAPIKey: Bool {
        !KeychainStore.loadAPIKey().isEmpty
    }

    var currentModel: MistralModel {
        let saved = UserDefaults.standard.string(forKey: "mistral-model") ?? MistralModel.small.rawValue
        return MistralModel(rawValue: saved) ?? .small
    }

    func reset() {
        messages = []
        errorMessage = nil
        activeCaseStarted = false
    }

    func startNewCase(setting: ClinicalSettingPreset, focusTopic: String = "") async {
        selectedSetting = setting
        messages = []
        errorMessage = nil
        activeCaseStarted = true

        let systemPrompt = buildSystemPrompt(setting: setting, focusTopic: focusTopic)
        messages.append(ChatTurn(role: .system, text: systemPrompt))
        messages.append(ChatTurn(role: .user, text: "Starte jetzt einen neuen, realistischen klinischen Fall im Setting \(setting.rawValue). Gib mir zunächst nur die kurze Meldung der Pflege / ZNA-Triage und warte auf mein Vorgehen."))
        await requestCompletion()
    }

    func sendUserMessage(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isLoading else { return }
        errorMessage = nil
        messages.append(ChatTurn(role: .user, text: trimmed))
        await requestCompletion()
    }

    func testConnection(apiKey: String, model: MistralModel) async throws -> String {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw MistralError.missingAPIKey }

        let payload: [String: Any] = [
            "model": model.rawValue,
            "max_tokens": 24,
            "messages": [
                ["role": "user", "content": "Antworte nur mit: Verbindung OK"]
            ]
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(trimmed)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw MistralError.invalidResponse }
        if !(200...299).contains(http.statusCode) {
            let bodyText = String(data: data, encoding: .utf8) ?? "Unbekannter Fehler"
            throw MistralError.apiError(http.statusCode, String(bodyText.prefix(160)))
        }
        return "Verbindung zu \(model.rawValue) erfolgreich!"
    }

    private func requestCompletion() async {
        let apiKey = KeychainStore.loadAPIKey()
        guard !apiKey.isEmpty else {
            errorMessage = MistralError.missingAPIKey.localizedDescription
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let apiMessages = messages.map { ["role": $0.role.rawValue, "content": $0.text] }
            let payload: [String: Any] = [
                "model": currentModel.rawValue,
                "temperature": 0.65,
                "max_tokens": 750,
                "messages": apiMessages
            ]

            var request = URLRequest(url: endpoint)
            request.httpMethod = "POST"
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 35
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw MistralError.invalidResponse
            }
            guard (200...299).contains(http.statusCode) else {
                let body = String(data: data, encoding: .utf8) ?? "Fehler"
                throw MistralError.apiError(http.statusCode, String(body.prefix(180)))
            }

            let decoded = try JSONDecoder().decode(MistralResponse.self, from: data)
            guard let reply = decoded.choices.first?.message.content, !reply.isEmpty else {
                throw MistralError.invalidResponse
            }
            messages.append(ChatTurn(role: .assistant, text: reply))
            Haptics.light()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func buildSystemPrompt(setting: ClinicalSettingPreset, focusTopic: String) -> String {
        let topicHint = focusTopic.isEmpty ? "" : " Schwerpunkt-Thema: \(focusTopic)."
        return """
        Du bist ein erfahrener deutscher Oberarzt und klinischer Fall-Simulator für einen jungen Arzt kurz vor dem Start in die Assistenzarztzeit (Setting: \(setting.rawValue)).\(topicHint)

        Regeln für die Simulation:
        1. Antworte auf Deutsch, prägnant, strukturiert und praxisnah (deutsche Klinikstandards: AWMF, DGK, ESC, deutsche Medikamentennamen & Dosierungen).
        2. Gib Befunde (Vitalparameter, körperliche Untersuchung, EKG-Beschreibung, BGA, Labor, Bildgebung) erst preis, wenn der Nutzer sie aktiv anfordert.
        3. Wenn der Nutzer eine gefährliche Red Flag übersieht oder eine riskante Anordnung trifft, reagiere realistisch über den Patientenverlauf oder einen kurzen Hinweis der Pflege.
        4. Halte deine Antworten gut lesbar fürs iPhone (kurze Absätze, klare Bulletpoints für Vitalwerte/Labor).
        5. Wenn der Nutzer „Oberarzt-Feedback“ oder „Auflösung“ anfordert, beende den Fall mit einer strukturierten Auswertung:
           - Diagnose & Kernbefund
           - Was lief stark?
           - Wichtige Red Flags / Verbesserungen
           - 2 Merksätze für den echten Dienst.
        """
    }

    var visibleMessages: [ChatTurn] {
        // Hide the initial system prompt and synthetic starter prompt
        Array(messages.dropFirst(2))
    }
}

private struct MistralResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}
