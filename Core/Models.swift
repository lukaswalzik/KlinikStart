import Foundation

// MARK: - Curriculum & Phases

struct CurriculumManifest: Codable {
    let version: Int
    let phases: [Phase]
}

struct Phase: Codable, Identifiable, Hashable {
    let id: String
    let number: Int
    let title: String
    let subtitle: String
    let months: String
    let icon: String
    let accent: String
    let goal: String
    let lessons: [LessonSummary]
}

struct LessonSummary: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let minutes: Int
    let category: String
    let difficulty: String
}

// MARK: - Full Lesson Content

struct Lesson: Codable, Identifiable {
    let id: String
    let title: String
    let category: String
    let minutes: Int
    let clinicalHook: String
    let objective: String
    let keyTakeaways: [String]
    let redFlags: [String]
    let sections: [LessonSection]
    let questions: [QuizQuestion]
    let cards: [Flashcard]
}

struct LessonSection: Codable, Identifiable {
    var id: String { title }
    let title: String
    let blocks: [ContentBlock]
}

struct ContentBlock: Codable, Identifiable {
    enum BlockType: String, Codable {
        case text
        case bullets
        case table
        case pearl
        case redFlag
        case practice
        case ecg
        case lab
    }

    let type: BlockType
    let title: String?
    let content: String?
    let items: [String]?
    let columns: [String]?
    let rows: [[String]]?
    let ecgPreset: String?
    let labItems: [LabItem]?
    let caption: String?

    var id: String {
        "\(type.rawValue)-\(title ?? "")-\(ecgPreset ?? "")-\((content ?? "").prefix(24))-\(items?.count ?? 0)-\(labItems?.count ?? 0)-\(rows?.count ?? 0)"
    }

    var isValid: Bool {
        switch type {
        case .text, .pearl, .redFlag, .practice:
            return !(content ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .bullets:
            guard let items, !items.isEmpty else { return false }
            return items.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        case .table:
            guard let columns, let rows, columns.count >= 2, !rows.isEmpty else { return false }
            return columns.allSatisfy { !$0.isEmpty } && rows.allSatisfy { $0.count == columns.count }
        case .ecg:
            guard let ecgPreset else { return false }
            return ECGPreset(rawValue: ecgPreset) != nil
        case .lab:
            guard let labItems, !labItems.isEmpty else { return false }
            return labItems.allSatisfy { !$0.name.isEmpty && !$0.value.isEmpty }
        }
    }
}

// MARK: - Medical Visual Models

enum ECGPreset: String, Codable, CaseIterable {
    case sinus
    case afib
    case stemi
    case avblock3
    case vtach
    case hyperkalemia
    case lbbb
    case svt
    case brady

    var label: String {
        switch self {
        case .sinus: return "Sinusrhythmus · 72/min"
        case .afib: return "Vorhofflimmern · ~118/min"
        case .stemi: return "STEMI (V2–V4) · 94/min"
        case .avblock3: return "AV-Block III° · 38/min"
        case .vtach: return "Kammertachykardie · 165/min"
        case .hyperkalemia: return "Hyperkaliämie · Zelt-T"
        case .lbbb: return "Linksschenkelblock · QRS 150 ms"
        case .svt: return "SVT (AVNRT) · 175/min"
        case .brady: return "Sinusbradykardie · 44/min"
        }
    }

    var paperSpeedLabel: String {
        "25 mm/s · 10 mm/mV"
    }
}

struct LabItem: Codable, Identifiable, Hashable {
    enum Status: String, Codable, Hashable {
        case low
        case normal
        case high
        case criticalLow
        case criticalHigh
    }

    var id: String { "\(name)-\(value)-\(unit)" }
    let name: String
    let value: String
    let unit: String
    let reference: String
    let status: Status
}

struct Vitals: Codable, Hashable {
    let hr: Int
    let bpSys: Int
    let bpDia: Int
    let spo2: Int
    let rr: Int
    let temp: Double
    let gcs: Int
}

// MARK: - Quiz & Flashcards

struct QuizQuestion: Codable, Identifiable {
    let id: String
    let prompt: String
    let ecgPreset: String?
    let labItems: [LabItem]?
    let options: [String]
    let correctIndex: Int
    let explanation: String

    var isValid: Bool {
        guard !id.isEmpty,
              !prompt.isEmpty,
              !explanation.isEmpty,
              options.count >= 2,
              options.indices.contains(correctIndex),
              options.allSatisfy({ !$0.isEmpty }) else {
            return false
        }
        if let ecgPreset, ECGPreset(rawValue: ecgPreset) == nil {
            return false
        }
        return true
    }
}

struct Flashcard: Codable, Identifiable, Hashable {
    let id: String
    let front: String
    let back: String
    let tag: String
}

struct DeckCard: Identifiable, Hashable {
    let lessonID: String
    let lessonTitle: String
    let phaseID: String
    let card: Flashcard

    var id: String { card.id }
}

// MARK: - Clinical Cases

struct ClinicalCaseCatalog: Codable {
    let cases: [ClinicalCase]
}

struct ClinicalCase: Codable, Identifiable {
    let id: String
    let title: String
    let setting: String
    let category: String
    let difficulty: String
    let minutes: Int
    let presentation: String
    let vitals: Vitals
    let steps: [CaseStep]
    let debrief: CaseDebrief

    var isValid: Bool {
        !id.isEmpty && !title.isEmpty && !presentation.isEmpty && !steps.isEmpty
            && steps.allSatisfy { $0.isValid }
            && !debrief.summary.isEmpty && !debrief.keyActions.isEmpty
    }
}

struct CaseStep: Codable, Identifiable {
    let id: String
    let title: String
    let narrative: String
    let ecgPreset: String?
    let labItems: [LabItem]?
    let question: String
    let options: [String]
    let correctIndex: Int
    let feedback: String

    var isValid: Bool {
        guard !id.isEmpty, !title.isEmpty, !narrative.isEmpty, !question.isEmpty,
              !feedback.isEmpty, options.count >= 2, options.indices.contains(correctIndex) else {
            return false
        }
        if let ecgPreset, ECGPreset(rawValue: ecgPreset) == nil {
            return false
        }
        return true
    }
}

struct CaseDebrief: Codable {
    let summary: String
    let keyActions: [String]
    let pitfall: String
}

// MARK: - Kitteltasche / Pocket Reference

struct ReferenceCatalog: Codable {
    let categories: [ReferenceCategory]
}

struct ReferenceCategory: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let icon: String
    let accent: String
    let items: [ReferenceItem]
}

struct ReferenceItem: Codable, Identifiable, Hashable {
    var id: String { "\(name)-\(value)" }
    let name: String
    let value: String
    let note: String
}
