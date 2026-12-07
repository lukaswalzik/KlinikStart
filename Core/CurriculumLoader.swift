import Foundation

enum CurriculumError: Error, LocalizedError {
    case missingFile(String)
    case invalidManifest(String)
    case missingLessonFile(String)
    case invalidLesson(String, String)
    case duplicateCardID(String)
    case invalidCase(String)
    case invalidDrill(String)
    case invalidPager(String)
    case emptyReference

    var errorDescription: String? {
        switch self {
        case .missingFile(let name): return "Datei fehlt: \(name)"
        case .invalidManifest(let msg): return "Ungültiger Lehrplan: \(msg)"
        case .missingLessonFile(let id): return "Lektionsdatei fehlt: \(id).json"
        case .invalidLesson(let id, let msg): return "Ungültige Lektion \(id): \(msg)"
        case .duplicateCardID(let id): return "Doppelte Karten-ID: \(id)"
        case .invalidCase(let id): return "Ungültiger Fall: \(id)"
        case .invalidDrill(let id): return "Ungültiger Befund-Drill: \(id)"
        case .invalidPager(let id): return "Ungültiges Pager-Szenario: \(id)"
        case .emptyReference: return "Kitteltasche enthält keine Kategorien."
        }
    }
}

struct CurriculumBundle {
    let phases: [Phase]
    let lessonsByID: [String: Lesson]
    let cases: [ClinicalCase]
    let drills: [DiagnosticDrill]
    let pagerScenarios: [PagerScenario]
    let referenceCategories: [ReferenceCategory]

    var allLessonSummaries: [LessonSummary] {
        phases.flatMap { $0.lessons }
    }

    var allDeckCards: [DeckCard] {
        phases.flatMap { phase in
            phase.lessons.flatMap { summary -> [DeckCard] in
                guard let lesson = lessonsByID[summary.id] else { return [] }
                return lesson.cards.map { card in
                    DeckCard(
                        lessonID: summary.id,
                        lessonTitle: summary.title,
                        phaseID: phase.id,
                        card: card
                    )
                }
            }
        }
    }

    var allQuestions: [(lessonID: String, lessonTitle: String, question: QuizQuestion)] {
        allLessonSummaries.flatMap { summary -> [(String, String, QuizQuestion)] in
            guard let lesson = lessonsByID[summary.id] else { return [] }
            return lesson.questions.map { (summary.id, summary.title, $0) }
        }
    }

    func drills(for modality: DiagnosticDrill.Modality?) -> [DiagnosticDrill] {
        guard let modality else { return drills }
        return drills.filter { $0.modality == modality }
    }

    func phase(for lessonID: String) -> Phase? {
        phases.first { $0.lessons.contains { $0.id == lessonID } }
    }

    func nextLesson(after lessonID: String) -> LessonSummary? {
        let all = allLessonSummaries
        guard let idx = all.firstIndex(where: { $0.id == lessonID }), idx + 1 < all.count else {
            return nil
        }
        return all[idx + 1]
    }

    static func load(from directory: URL) throws -> CurriculumBundle {
        let decoder = JSONDecoder()

        let manifestURL = directory.appendingPathComponent("curriculum.json")
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            throw CurriculumError.missingFile("curriculum.json")
        }
        let manifest = try decoder.decode(CurriculumManifest.self, from: Data(contentsOf: manifestURL))
        guard !manifest.phases.isEmpty else {
            throw CurriculumError.invalidManifest("Keine Phasen vorhanden.")
        }

        let allSummaries = manifest.phases.flatMap { $0.lessons }
        guard !allSummaries.isEmpty else {
            throw CurriculumError.invalidManifest("Keine Lektionen vorhanden.")
        }
        guard Set(manifest.phases.map(\.id)).count == manifest.phases.count else {
            throw CurriculumError.invalidManifest("Doppelte Phasen-ID.")
        }
        guard Set(allSummaries.map(\.id)).count == allSummaries.count else {
            throw CurriculumError.invalidManifest("Doppelte Lektions-ID.")
        }

        let lessonsDir = directory.appendingPathComponent("lessons", isDirectory: true)
        var lessonsByID: [String: Lesson] = [:]
        var seenCardIDs = Set<String>()

        for summary in allSummaries {
            let fileURL = lessonsDir.appendingPathComponent("\(summary.id).json")
            guard FileManager.default.fileExists(atPath: fileURL.path) else {
                throw CurriculumError.missingLessonFile(summary.id)
            }
            let lesson = try decoder.decode(Lesson.self, from: Data(contentsOf: fileURL))
            guard lesson.id == summary.id else {
                throw CurriculumError.invalidLesson(summary.id, "ID stimmt nicht mit Dateiname überein.")
            }
            guard !lesson.sections.isEmpty else {
                throw CurriculumError.invalidLesson(summary.id, "Keine Abschnitte.")
            }
            guard !lesson.keyTakeaways.isEmpty else {
                throw CurriculumError.invalidLesson(summary.id, "Keine Merksätze.")
            }
            guard lesson.sections.allSatisfy({ !$0.title.isEmpty && !$0.blocks.isEmpty && $0.blocks.allSatisfy(\.isValid) }) else {
                throw CurriculumError.invalidLesson(summary.id, "Ungültiger Inhaltsblock.")
            }
            guard !lesson.questions.isEmpty,
                  Set(lesson.questions.map(\.id)).count == lesson.questions.count,
                  lesson.questions.allSatisfy(\.isValid) else {
                throw CurriculumError.invalidLesson(summary.id, "Ungültige Quiz-Frage.")
            }
            guard !lesson.cards.isEmpty else {
                throw CurriculumError.invalidLesson(summary.id, "Keine Karteikarten.")
            }
            for card in lesson.cards {
                guard !card.id.isEmpty, !card.front.isEmpty, !card.back.isEmpty else {
                    throw CurriculumError.invalidLesson(summary.id, "Leere Karteikarte.")
                }
                guard seenCardIDs.insert(card.id).inserted else {
                    throw CurriculumError.duplicateCardID(card.id)
                }
            }
            lessonsByID[summary.id] = lesson
        }

        // Load clinical cases
        let casesURL = directory.appendingPathComponent("cases.json")
        guard FileManager.default.fileExists(atPath: casesURL.path) else {
            throw CurriculumError.missingFile("cases.json")
        }
        let caseCatalog = try decoder.decode(ClinicalCaseCatalog.self, from: Data(contentsOf: casesURL))
        guard !caseCatalog.cases.isEmpty,
              Set(caseCatalog.cases.map(\.id)).count == caseCatalog.cases.count else {
            throw CurriculumError.invalidCase("Leere oder doppelte Fall-IDs.")
        }
        for c in caseCatalog.cases where !c.isValid {
            throw CurriculumError.invalidCase(c.id)
        }

        // Load blind diagnostic drills (EKG, BGA, Labor)
        let drillsURL = directory.appendingPathComponent("drills.json")
        guard FileManager.default.fileExists(atPath: drillsURL.path) else {
            throw CurriculumError.missingFile("drills.json")
        }
        let drillCatalog = try decoder.decode(DrillCatalog.self, from: Data(contentsOf: drillsURL))
        guard !drillCatalog.drills.isEmpty,
              Set(drillCatalog.drills.map(\.id)).count == drillCatalog.drills.count else {
            throw CurriculumError.invalidDrill("Leere oder doppelte Drill-IDs.")
        }
        for d in drillCatalog.drills where !d.isValid {
            throw CurriculumError.invalidDrill(d.id)
        }

        // Load Nachtdienst-Pager triage scenarios
        let pagerURL = directory.appendingPathComponent("pager.json")
        guard FileManager.default.fileExists(atPath: pagerURL.path) else {
            throw CurriculumError.missingFile("pager.json")
        }
        let pagerCatalog = try decoder.decode(PagerCatalog.self, from: Data(contentsOf: pagerURL))
        guard !pagerCatalog.scenarios.isEmpty,
              Set(pagerCatalog.scenarios.map(\.id)).count == pagerCatalog.scenarios.count else {
            throw CurriculumError.invalidPager("Leere oder doppelte Pager-IDs.")
        }
        for s in pagerCatalog.scenarios where !s.isValid {
            throw CurriculumError.invalidPager(s.id)
        }

        // Load pocket reference
        let refURL = directory.appendingPathComponent("reference.json")
        guard FileManager.default.fileExists(atPath: refURL.path) else {
            throw CurriculumError.missingFile("reference.json")
        }
        let refCatalog = try decoder.decode(ReferenceCatalog.self, from: Data(contentsOf: refURL))
        guard !refCatalog.categories.isEmpty,
              refCatalog.categories.allSatisfy({ !$0.items.isEmpty }) else {
            throw CurriculumError.emptyReference
        }

        return CurriculumBundle(
            phases: manifest.phases,
            lessonsByID: lessonsByID,
            cases: caseCatalog.cases,
            drills: drillCatalog.drills,
            pagerScenarios: pagerCatalog.scenarios,
            referenceCategories: refCatalog.categories
        )
    }
}
