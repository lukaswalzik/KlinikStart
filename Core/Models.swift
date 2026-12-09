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

// MARK: - Medical Visual Models (16 Clinical ECG Patterns)

enum ECGPreset: String, Codable, CaseIterable, Identifiable {
    case sinus
    case brady
    case afib
    case aflutter
    case svt
    case stemi
    case pericarditis
    case lbbb
    case rbbb
    case avblock2m1
    case avblock3
    case vtach
    case torsade
    case hyperkalemia
    case wpw
    case pacemaker

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sinus: return "Sinusrhythmus · 72/min"
        case .brady: return "Sinusbradykardie · 44/min"
        case .afib: return "Vorhofflimmern · ~118/min"
        case .aflutter: return "Vorhofflattern (3:1) · ~100/min"
        case .svt: return "SVT (AVNRT) · 175/min"
        case .stemi: return "STEMI (V2–V4) · 94/min"
        case .pericarditis: return "Akute Perikarditis · Konkave ST↑"
        case .lbbb: return "Linksschenkelblock · QRS 150 ms"
        case .rbbb: return "Rechtsschenkelblock · rSR' (V1)"
        case .avblock2m1: return "AV-Block II° Typ Wenckebach"
        case .avblock3: return "AV-Block III° · 38/min"
        case .vtach: return "Kammertachykardie · 165/min"
        case .torsade: return "Torsade de Pointes · Polymorphe VT"
        case .hyperkalemia: return "Hyperkaliämie · Zelt-T"
        case .wpw: return "WPW-Syndrom · Delta-Welle"
        case .pacemaker: return "VVI-Schrittmacher · Spikes"
        }
    }

    var shortCategory: String {
        switch self {
        case .sinus, .brady: return "Basisrhythmus"
        case .afib, .aflutter, .svt: return "Supraventrikulär"
        case .stemi, .pericarditis: return "ST-Strecke"
        case .lbbb, .rbbb, .wpw: return "QRS & Leitung"
        case .avblock2m1, .avblock3, .pacemaker: return "AV-Block & SM"
        case .vtach, .torsade, .hyperkalemia: return "Hochrisiko-Notfall"
        }
    }

    var atlasKeyClue: String {
        switch self {
        case .sinus:
            return "Positive P-Welle vor jedem schmalen QRS, konstante PQ-Zeit (120–200 ms), regelmäßiger R-R-Abstand."
        case .brady:
            return "Regelmäßiger Sinusrhythmus unter 60/min (hier ~44/min) – bei Symptomatik Medikation (Betablocker) & K⁺ prüfen."
        case .afib:
            return "Absolut unregelmäßige R-R-Abstände, fehlende P-Wellen, unruhige Flimmer-Grundlinie."
        case .aflutter:
            return "Klassische Sägezahn-Flatterwellen (~300/min) in II/III/aVF ohne isoelektrische Linie, regelmäßige 3:1-Überleitung (~100/min)."
        case .svt:
            return "Streng regelmäßige, hochfrequente Schmalkomplex-Tachykardie (~175/min) ohne sicher abgrenzbare P-Wellen."
        case .stemi:
            return "Konvexe („Grabstein“-)ST-Hebung aus dem absteigenden R in ≥ 2 benachbarten Ableitungen → Katheterlabor alarmieren!"
        case .pericarditis:
            return "Diffuse konkave (sattelförmige) ST-Hebung aus dem J-Punkt + diskrete PQ-Senkung, keine reziproken Senkungen."
        case .lbbb:
            return "Breiter QRS (≥ 120 ms), plumpe M-förmige R-Zacke (I, aVL, V5–V6) mit diskordanter ST-Senkung & T-Negativierung."
        case .rbbb:
            return "Breiter QRS (≥ 120 ms) mit typischer rSR'-Konfiguration („Hasenohren“/M-Form) in V1–V2 und diskordanter T-Negativierung."
        case .avblock2m1:
            return "PQ-Zeit verlängert sich von Schlag zu Schlag schrittweise, bis eine P-Welle nicht übergeleitet wird (QRS-Ausfall)."
        case .avblock3:
            return "Vollständige AV-Dissoziation: P-Wellen marschieren unabhängig vom langsamen, breiten Kammer-Ersatzrhythmus (~38/min)."
        case .vtach:
            return "Regelmäßige, schnelle Breitkomplex-Tachykardie (~165/min) – bis zum Beweis des Gegenteils immer wie eine VT behandeln!"
        case .torsade:
            return "Polymorphe Kammertachykardie mit spindelförmig wechselnder Amplitude („Spitzenumkehr“) – oft bei QTc > 500 ms → Magnesium 2 g i.v.!"
        case .hyperkalemia:
            return "Schmalbasige, spitz-hohe Zelt-T-Wellen, abgeflachte P-Wellen und verbreiterter QRS → sofort Calciumgluconat 10 % 10 ml i.v.!"
        case .wpw:
            return "Verkürzte PQ-Zeit (< 120 ms) mit schräg ansteigender Delta-Welle am QRS-Anfang (akzessorische Leitungsbahn)."
        case .pacemaker:
            return "Scharfer vertikaler Schrittmacher-Spike unmittelbar vor einem breiten, linksschenkelblockartigen stimulierten QRS."
        }
    }

    var bpmEstimate: Int {
        switch self {
        case .sinus: return 72
        case .brady: return 44
        case .afib: return 118
        case .aflutter: return 100
        case .svt: return 176
        case .stemi: return 94
        case .pericarditis: return 83
        case .lbbb: return 75
        case .rbbb: return 77
        case .avblock2m1: return 62
        case .avblock3: return 38
        case .vtach: return 165
        case .torsade: return 220
        case .hyperkalemia: return 67
        case .wpw: return 75
        case .pacemaker: return 70
        }
    }

    var paperSpeedLabel: String {
        "25 mm/s · 10 mm/mV"
    }
}

/// Converts logical ECG paper millimetres to the display at 25 mm/s and 10 mm/mV.
struct ECGPaperScale {
    static let speed = 25.0
    static let millimetresPerMillivolt = 10.0
    static let calibrationWidth = 7.0
    static let traceWidth = 95.0
    static let totalWidth = calibrationWidth + traceWidth

    // The live surface uses the entire width (no calibration pulse).
    static let sweepDuration = totalWidth / speed

    static func sweepPosition(at time: Double) -> Double {
        let phase = time.truncatingRemainder(dividingBy: sweepDuration)
        return (phase < 0 ? phase + sweepDuration : phase) / sweepDuration
    }

    static func caliperMilliseconds(between first: Double, and second: Double) -> Int {
        Int((intervalSeconds(between: first, and: second) * 100).rounded()) * 10
    }

    static func canDraw(width: Double, height: Double) -> Bool {
        width.isFinite && height.isFinite && width >= 1 && height >= 1
    }

    let displayWidth: Double

    var pointsPerMillimetre: Double { displayWidth / Self.totalWidth }

    func traceTime(at millimetres: Double) -> Double {
        (millimetres - Self.calibrationWidth) / Self.speed
    }

    static func intervalSeconds(between first: Double, and second: Double) -> Double {
        abs(second - first) * totalWidth / speed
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

// MARK: - Diagnostic Blind Drills (EKG, BGA & Labor Trainer)

struct DrillCatalog: Codable {
    let drills: [DiagnosticDrill]
}

struct DiagnosticDrill: Codable, Identifiable {
    enum Modality: String, Codable, CaseIterable, Identifiable {
        case ecg
        case bga
        case lab

        var id: String { rawValue }

        var title: String {
            switch self {
            case .ecg: return "EKG"
            case .bga: return "BGA"
            case .lab: return "Labor"
            }
        }

        var icon: String {
            switch self {
            case .ecg: return "waveform.path.ecg"
            case .bga: return "lungs.fill"
            case .lab: return "testtube.2"
            }
        }
    }

    let id: String
    let modality: Modality
    let difficulty: String
    let clinicalContext: String
    let ecgPreset: String?
    let ecgLeadHint: String?
    let labItems: [LabItem]?
    let question: String
    let options: [String]
    let correctIndex: Int
    let diagnosisTitle: String
    let keyFindings: [String]
    let immediateAction: String

    var isValid: Bool {
        guard !id.isEmpty,
              !clinicalContext.isEmpty,
              !question.isEmpty,
              !diagnosisTitle.isEmpty,
              !keyFindings.isEmpty,
              !immediateAction.isEmpty,
              options.count == 4,
              options.indices.contains(correctIndex),
              options.allSatisfy({ !$0.isEmpty }) else {
            return false
        }
        switch modality {
        case .ecg:
            guard let ecgPreset, ECGPreset(rawValue: ecgPreset) != nil else { return false }
            return true
        case .bga, .lab:
            guard let labItems, !labItems.isEmpty else { return false }
            return labItems.allSatisfy { !$0.name.isEmpty && !$0.value.isEmpty }
        }
    }
}

// MARK: - Nachtdienst-Pager Triage Scenarios

struct PagerCatalog: Codable {
    let scenarios: [PagerScenario]
}

struct PagerScenario: Codable, Identifiable {
    let id: String
    let shiftTime: String
    let title: String
    let difficulty: String
    let calls: [PagerCall]
    let phoneOrderPrompt: String
    let phoneOrderOptions: [String]
    let phoneOrderCorrectIndex: Int
    let phoneOrderFeedback: String
    let oberarztPearl: String

    var sortedCorrectCallIDs: [String] {
        calls.sorted { $0.priorityRank < $1.priorityRank }.map(\.id)
    }

    var mostUrgentCall: PagerCall? {
        calls.first { $0.priorityRank == 1 }
    }

    var isValid: Bool {
        guard !id.isEmpty,
              !shiftTime.isEmpty,
              !title.isEmpty,
              calls.count == 3,
              Set(calls.map(\.id)).count == 3,
              Set(calls.map(\.priorityRank)) == Set([1, 2, 3]),
              calls.allSatisfy({ $0.isValid }),
              !phoneOrderPrompt.isEmpty,
              phoneOrderOptions.count == 4,
              phoneOrderOptions.indices.contains(phoneOrderCorrectIndex),
              phoneOrderOptions.allSatisfy({ !$0.isEmpty }),
              !phoneOrderFeedback.isEmpty,
              !oberarztPearl.isEmpty else {
            return false
        }
        return true
    }
}

struct PagerCall: Codable, Identifiable, Hashable {
    let id: String
    let station: String
    let caller: String
    let message: String
    let priorityRank: Int
    let urgencyLabel: String
    let reasoning: String

    var isValid: Bool {
        !id.isEmpty && !station.isEmpty && !caller.isEmpty && !message.isEmpty
            && (1...3).contains(priorityRank) && !urgencyLabel.isEmpty && !reasoning.isEmpty
    }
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
