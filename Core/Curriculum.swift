import Foundation

struct Level: Codable, Identifiable {
    let id: String
    let title: String
    let weeks: String
    var lessons: [LessonReference]
    var goal: String? = nil
    var practice: String? = nil
}

struct LessonReference: Codable, Identifiable {
    let id: String
    let title: String
    let minutes: Int?
}

struct Lesson: Codable {
    let id: String
    let objective: String
    let sections: [Section]
    let cards: [Flashcard]
    let questions: [Question]
    let sources: [Source]

    var topic: String? = nil
    var clinicalCase: ClinicalCase? = nil

    struct ClinicalCase: Codable {
        let title: String
        let opening: String
        let findings: [Finding]
        let decision: Question

        struct Finding: Codable {
            let title: String
            let text: String
            var checkpoint: Question? = nil
        }

        var isValid: Bool {
            !title.isEmpty && !opening.isEmpty && !findings.isEmpty
                && findings.allSatisfy { !$0.title.isEmpty && !$0.text.isEmpty && $0.checkpoint?.isUsable != false }
                && decision.options.count >= 2 && decision.options.indices.contains(decision.correctIndex)
                && !decision.prompt.isEmpty && !decision.explanation.isEmpty
        }
    }

    struct Section: Codable {
        let title: String
        let body: String
        var recallCardID: String? = nil
        let blocks: [Block]?

        init(title: String, body: String, blocks: [Block]? = nil) {
            self.title = title
            self.body = body
            self.blocks = blocks
        }

        func presentation(from bundledSections: [Section]) -> [Block]? {
            blocks ?? bundledSections.first { $0.title == title && $0.body == body }?.blocks
        }
    }

    struct Block: Codable {
        enum Kind: String, Codable {
            case paragraph, heading, table, note, disclosure, image
        }

        let kind: Kind
        let title: String?
        let text: String?
        let table: Table?
        let image: Illustration?

        var isValid: Bool {
            switch kind {
            case .paragraph, .heading:
                return !(text ?? "").isEmpty
            case .note, .disclosure:
                return !(title ?? "").isEmpty && !(text ?? "").isEmpty
            case .table:
                return table?.isValid == true
            case .image:
                return image?.isValid == true
            }
        }
    }

    struct Table: Codable {
        let columns: [String]
        let rows: [[String]]
        let caption: String?

        var isValid: Bool {
            columns.count >= 2 && !rows.isEmpty
                && columns.allSatisfy { !$0.isEmpty }
                && rows.allSatisfy { $0.count == columns.count }
        }
    }

    struct Illustration: Codable {
        let data: Data
        let alt: String
        let caption: String?

        var isValid: Bool {
            !data.isEmpty && !alt.isEmpty
        }
    }

    struct Source: Codable {
        let title: String
        let url: URL
    }
}

struct Flashcard: Codable, Identifiable {
    let id: String
    let prompt: String
    let answer: String
}

struct Question: Codable, Identifiable {
    let id: String
    let prompt: String
    let options: [String]
    let correctIndex: Int
    let explanation: String
    var afterSection: Int? = nil
    var worksheet: Worksheet? = nil
}

extension Question {
    struct Worksheet: Codable {
        let prompt: String
        let rows: [String]
        let order: [Int]?
        let correctRow: Int?
        let number: Double?
        let unit: String?
        let hint: String
        let explanation: String

        var isValid: Bool {
            guard !prompt.isEmpty, !hint.isEmpty, !explanation.isEmpty,
                  rows.allSatisfy({ !$0.isEmpty }) else { return false }
            if let order {
                return number == nil && correctRow == nil && unit == nil && rows.count >= 2
                    && order.sorted() == Array(rows.indices)
            }
            if let correctRow {
                return rows.count >= 2 && rows.indices.contains(correctRow) && number == nil && unit == nil
            }
            return number?.isFinite == true && !(unit ?? "").isEmpty
        }

        func accepts(_ input: String) -> Bool {
            let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: ",", with: ".")
            guard let number, let value = Double(normalized), value.isFinite else { return false }
            return abs(number - value) < 0.000001
        }
    }

    var isUsable: Bool {
        !prompt.isEmpty && !explanation.isEmpty && options.count >= 2
            && options.indices.contains(correctIndex) && options.allSatisfy { !$0.isEmpty }
            && worksheet?.isValid != false
    }
}

struct Curriculum {
    let levels: [Level]
    let content: [String: Lesson]

    var lessons: [LessonReference] {
        levels.flatMap { $0.lessons }
    }

    init(directory: URL) throws {
        let decoder = JSONDecoder()
        let index = directory.appendingPathComponent("curriculum.json")
        let manifest = try decoder.decode(Manifest.self, from: Data(contentsOf: index))
        let lessonDirectory = directory.appendingPathComponent("lessons", isDirectory: true)
        let files = try FileManager.default.contentsOfDirectory(
            at: lessonDirectory, includingPropertiesForKeys: nil, options: .skipsHiddenFiles
        )
        let includedLessons = try files.filter { $0.pathExtension == "json" }.map { file in
            let lesson = try decoder.decode(Lesson.self, from: Data(contentsOf: file))
            guard lesson.id == file.deletingPathExtension().lastPathComponent else {
                throw ContentError.invalidLesson(lesson.id)
            }
            return lesson
        }
        try self.init(levels: manifest.levels, includedLessons: includedLessons)
    }

    init(levels: [Level], includedLessons: [Lesson]) throws {
        let references = levels.flatMap { $0.lessons }
        let knownIDs = Set(references.map(\.id))
        guard !references.isEmpty,
              Set(levels.map(\.id)).count == levels.count,
              knownIDs.count == references.count else {
            throw ContentError.invalidManifest
        }
        var lessonsByID: [String: Lesson] = [:]
        var cardIDs = Set<String>()

        for lesson in includedLessons {
            guard knownIDs.contains(lesson.id),
                  lessonsByID[lesson.id] == nil,
                  !lesson.sections.isEmpty,
                  lesson.clinicalCase?.isValid != false,
                  lesson.sections.allSatisfy({ section in
                      if let id = section.recallCardID, !lesson.cards.contains(where: { $0.id == id }) { return false }
                      guard let blocks = section.blocks else { return true }
                      return !blocks.isEmpty && blocks.allSatisfy { $0.isValid }
                  }),
                  Set(lesson.questions.map(\.id)).count == lesson.questions.count,
                  lesson.questions.allSatisfy({ $0.options.count >= 2 && $0.options.indices.contains($0.correctIndex) && $0.worksheet?.isValid != false && lesson.sections.indices.contains($0.afterSection ?? lesson.sections.count - 1) }) else {
                throw ContentError.invalidLesson(lesson.id)
            }
            for card in lesson.cards {
                guard cardIDs.insert(card.id).inserted else {
                    throw ContentError.duplicateCard(card.id)
                }
            }
            lessonsByID[lesson.id] = lesson
        }

        self.levels = levels
        content = lessonsByID
    }

    func level(for lessonID: String) -> Level? {
        levels.first { $0.lessons.contains { $0.id == lessonID } }
    }

    private struct Manifest: Decodable {
        let levels: [Level]
    }
}

struct LessonCard: Identifiable {
    let lessonID: String
    let card: Flashcard

    var id: String { card.id }
}
