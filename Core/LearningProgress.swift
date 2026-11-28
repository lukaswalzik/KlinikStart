import Foundation

struct LearningProgress: Codable {
    private(set) var completedLessonIDs: Set<String> = []
    private(set) var reviews: [String: Review] = [:]

    private(set) var sectionBookmarks: [String: Int]?
    private(set) var completedCases: Set<String>?

    mutating func bookmark(_ section: Int, for lessonID: String) {
        if sectionBookmarks == nil { sectionBookmarks = [:] }
        sectionBookmarks?[lessonID] = section
    }

    mutating func finishCase(_ lessonID: String) {
        if completedCases == nil { completedCases = [] }
        completedCases?.insert(lessonID)
    }

    func completedCount(in lessons: [LessonReference]) -> Int {
        lessons.filter { completedLessonIDs.contains($0.id) }.count
    }

    func nextLesson(in curriculum: Curriculum) -> LessonReference? {
        curriculum.lessons.first { !completedLessonIDs.contains($0.id) && curriculum.content[$0.id] != nil }
    }

    func unlockedCards(in curriculum: Curriculum) -> [LessonCard] {
        curriculum.lessons.flatMap { reference -> [LessonCard] in
            guard completedLessonIDs.contains(reference.id) else { return [] }
            return (curriculum.content[reference.id]?.cards ?? []).map {
                LessonCard(lessonID: reference.id, card: $0)
            }
        }
    }

    func dueCards(in curriculum: Curriculum, at date: Date) -> [LessonCard] {
        unlockedCards(in: curriculum).filter { card in
            reviews[card.id].map { $0.dueAt <= date } ?? true
        }
    }

    @discardableResult
    mutating func complete(_ lessonID: String, in curriculum: Curriculum) -> Bool {
        guard curriculum.content[lessonID] != nil else { return false }
        sectionBookmarks?.removeValue(forKey: lessonID)
        return completedLessonIDs.insert(lessonID).inserted
    }

    @discardableResult
    mutating func rate(_ card: LessonCard, as rating: ReviewRating, at date: Date) -> Bool {
        guard completedLessonIDs.contains(card.lessonID) else { return false }
        reviews[card.id] = Review.scheduled(after: rating, previous: reviews[card.id], at: date)
        return true
    }
}

enum ReviewRating: CaseIterable, Hashable {
    case again, hard, good

    var title: String {
        switch self {
        case .again: return "Nochmal"
        case .hard: return "Unsicher"
        case .good: return "Gewusst"
        }
    }
}

struct Review: Codable {
    let dueAt: Date
    let intervalDays: Int

    static func scheduled(after rating: ReviewRating, previous: Review?, at date: Date) -> Review {
        let lastInterval = min(90, max(0, previous?.intervalDays ?? 0))
        let days: Int
        switch rating {
        case .again: days = 0
        case .hard: days = max(1, lastInterval)
        case .good: days = min(90, max(3, lastInterval * 2))
        }
        let seconds = days == 0 ? 600 : Double(days) * 86_400
        return Review(dueAt: date.addingTimeInterval(seconds), intervalDays: days)
    }
}

struct ProgressStorage {
    private static let key = "learning-progress.v1"
    let defaults: UserDefaults

    func load() throws -> LearningProgress {
        guard let data = defaults.data(forKey: Self.key) else { return LearningProgress() }
        return try JSONDecoder().decode(LearningProgress.self, from: data)
    }

    func save(_ progress: LearningProgress) throws {
        let data = try JSONEncoder().encode(progress)
        defaults.set(data, forKey: Self.key)
    }
}
