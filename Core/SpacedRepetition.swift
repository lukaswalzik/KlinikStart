import Foundation

// MARK: - Spaced Repetition (SM-2)

enum CardRating: String, CaseIterable, Codable, Identifiable {
    case again
    case hard
    case good
    case easy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .again: return "Nochmal"
        case .hard: return "Schwer"
        case .good: return "Gut"
        case .easy: return "Leicht"
        }
    }
}

struct CardSchedule: Codable, Equatable {
    var dueAt: Date
    var intervalDays: Double
    var easeFactor: Double
    var repetitions: Int
    var lapses: Int

    static func next(after rating: CardRating, previous: CardSchedule?, at now: Date) -> CardSchedule {
        let prevEase = previous?.easeFactor ?? 2.5
        let prevInterval = previous?.intervalDays ?? 0
        let prevReps = previous?.repetitions ?? 0
        let prevLapses = previous?.lapses ?? 0

        switch rating {
        case .again:
            return CardSchedule(
                dueAt: now.addingTimeInterval(600), // 10 minutes
                intervalDays: 0,
                easeFactor: max(1.3, prevEase - 0.20),
                repetitions: 0,
                lapses: prevLapses + 1
            )

        case .hard:
            let days = prevReps == 0 ? 1.0 : max(1.0, min(90.0, round(prevInterval * 1.2)))
            return CardSchedule(
                dueAt: now.addingTimeInterval(days * 86_400),
                intervalDays: days,
                easeFactor: max(1.3, prevEase - 0.15),
                repetitions: max(1, prevReps),
                lapses: prevLapses
            )

        case .good:
            let days: Double
            if prevReps == 0 {
                days = 2.0
            } else if prevReps == 1 {
                days = 5.0
            } else {
                days = min(120.0, max(prevInterval + 1, round(prevInterval * prevEase)))
            }
            return CardSchedule(
                dueAt: now.addingTimeInterval(days * 86_400),
                intervalDays: days,
                easeFactor: min(3.0, prevEase),
                repetitions: prevReps + 1,
                lapses: prevLapses
            )

        case .easy:
            let days: Double
            if prevReps == 0 {
                days = 5.0
            } else {
                days = min(180.0, max(prevInterval + 2, round(prevInterval * prevEase * 1.3)))
            }
            return CardSchedule(
                dueAt: now.addingTimeInterval(days * 86_400),
                intervalDays: days,
                easeFactor: min(3.0, prevEase + 0.15),
                repetitions: prevReps + 1,
                lapses: prevLapses
            )
        }
    }

    static func previewLabel(for rating: CardRating, previous: CardSchedule?, at now: Date = Date()) -> String {
        let candidate = next(after: rating, previous: previous, at: now)
        if candidate.intervalDays < 1 {
            return "10 Min."
        }
        let d = Int(round(candidate.intervalDays))
        return d == 1 ? "1 Tag" : "\(d) Tage"
    }
}

// MARK: - User Study Progress (Backward-compatible across app updates)

struct StudyProgress: Codable {
    var completedLessonIDs: Set<String> = []
    var completedCaseIDs: Set<String> = []
    var solvedDrillIDs: Set<String> = []
    var drillAttempts: Int = 0
    var drillCorrect: Int = 0
    var quizBestScores: [String: Int] = [:]
    var schedules: [String: CardSchedule] = [:]
    var flaggedCardIDs: Set<String> = []
    var lessonNotes: [String: String] = [:]
    var activeDays: Set<String> = []
    var dailyReviewCounts: [String: Int] = [:]
    var dailyCardGoal: Int = 15
    var residencyStartDate: Date? = nil
    var hasSeenOnboarding: Bool = false

    enum CodingKeys: String, CodingKey {
        case completedLessonIDs
        case completedCaseIDs
        case solvedDrillIDs
        case drillAttempts
        case drillCorrect
        case quizBestScores
        case schedules
        case flaggedCardIDs
        case lessonNotes
        case activeDays
        case dailyReviewCounts
        case dailyCardGoal
        case residencyStartDate
        case hasSeenOnboarding
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        completedLessonIDs = try c.decodeIfPresent(Set<String>.self, forKey: .completedLessonIDs) ?? []
        completedCaseIDs = try c.decodeIfPresent(Set<String>.self, forKey: .completedCaseIDs) ?? []
        solvedDrillIDs = try c.decodeIfPresent(Set<String>.self, forKey: .solvedDrillIDs) ?? []
        drillAttempts = try c.decodeIfPresent(Int.self, forKey: .drillAttempts) ?? 0
        drillCorrect = try c.decodeIfPresent(Int.self, forKey: .drillCorrect) ?? 0
        quizBestScores = try c.decodeIfPresent([String: Int].self, forKey: .quizBestScores) ?? [:]
        schedules = try c.decodeIfPresent([String: CardSchedule].self, forKey: .schedules) ?? [:]
        flaggedCardIDs = try c.decodeIfPresent(Set<String>.self, forKey: .flaggedCardIDs) ?? []
        lessonNotes = try c.decodeIfPresent([String: String].self, forKey: .lessonNotes) ?? [:]
        activeDays = try c.decodeIfPresent(Set<String>.self, forKey: .activeDays) ?? []
        dailyReviewCounts = try c.decodeIfPresent([String: Int].self, forKey: .dailyReviewCounts) ?? [:]
        dailyCardGoal = try c.decodeIfPresent(Int.self, forKey: .dailyCardGoal) ?? 15
        residencyStartDate = try c.decodeIfPresent(Date.self, forKey: .residencyStartDate)
        hasSeenOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasSeenOnboarding) ?? false
    }

    // MARK: Day Formatting

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    mutating func recordActivity(at date: Date = Date(), reviewedCards: Int = 0) {
        let key = Self.dayKey(for: date)
        activeDays.insert(key)
        if reviewedCards > 0 {
            dailyReviewCounts[key, default: 0] += reviewedCards
        }
    }

    func reviewsToday(at date: Date = Date()) -> Int {
        dailyReviewCounts[Self.dayKey(for: date)] ?? 0
    }

    func currentStreak(at date: Date = Date(), calendar: Calendar = .current) -> Int {
        var streak = 0
        var cursor = calendar.startOfDay(for: date)
        if !activeDays.contains(Self.dayKey(for: cursor, calendar: calendar)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                return 0
            }
            cursor = yesterday
        }
        while activeDays.contains(Self.dayKey(for: cursor, calendar: calendar)) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    func daysUntilResidencyStart(from now: Date = Date(), calendar: Calendar = .current) -> Int? {
        guard let target = residencyStartDate else { return nil }
        let start = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: target)
        let diff = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(0, diff)
    }

    var drillAccuracyPercent: Int? {
        guard drillAttempts > 0 else { return nil }
        return Int(round(Double(drillCorrect) / Double(drillAttempts) * 100.0))
    }

    // MARK: Lesson & Card Queries

    func nextRecommendedLesson(in bundle: CurriculumBundle) -> LessonSummary? {
        bundle.allLessonSummaries.first { !completedLessonIDs.contains($0.id) }
    }

    func unlockedCards(in bundle: CurriculumBundle) -> [DeckCard] {
        bundle.allDeckCards.filter { completedLessonIDs.contains($0.lessonID) }
    }

    func dueCards(in bundle: CurriculumBundle, at now: Date = Date()) -> [DeckCard] {
        let eligible = bundle.allDeckCards.filter { item in
            if let schedule = schedules[item.id] {
                return schedule.dueAt <= now
            }
            return completedLessonIDs.contains(item.lessonID)
        }
        return eligible.sorted { lhs, rhs in
            let lDate = schedules[lhs.id]?.dueAt ?? Date.distantPast
            let rDate = schedules[rhs.id]?.dueAt ?? Date.distantPast
            return lDate < rDate
        }
    }

    func masteredCardCount(in bundle: CurriculumBundle) -> Int {
        bundle.allDeckCards.filter { item in
            guard let s = schedules[item.id] else { return false }
            return s.repetitions >= 2 && s.intervalDays >= 5
        }.count
    }

    func phaseProgress(for phase: Phase) -> Double {
        guard !phase.lessons.isEmpty else { return 0 }
        let done = phase.lessons.filter { completedLessonIDs.contains($0.id) }.count
        return Double(done) / Double(phase.lessons.count)
    }

    func completedCount(in phase: Phase) -> Int {
        phase.lessons.filter { completedLessonIDs.contains($0.id) }.count
    }

    // MARK: Mutations

    mutating func markLessonCompleted(_ lessonID: String, at date: Date = Date()) {
        completedLessonIDs.insert(lessonID)
        recordActivity(at: date)
    }

    mutating func recordQuizScore(lessonID: String, score: Int, at date: Date = Date()) {
        let prev = quizBestScores[lessonID] ?? 0
        if score > prev {
            quizBestScores[lessonID] = score
        }
        recordActivity(at: date)
    }

    mutating func rateCard(_ cardID: String, as rating: CardRating, at date: Date = Date()) {
        schedules[cardID] = CardSchedule.next(after: rating, previous: schedules[cardID], at: date)
        recordActivity(at: date, reviewedCards: 1)
    }

    mutating func toggleFlag(for cardID: String) {
        if flaggedCardIDs.contains(cardID) {
            flaggedCardIDs.remove(cardID)
        } else {
            flaggedCardIDs.insert(cardID)
        }
    }

    mutating func markCaseCompleted(_ caseID: String, at date: Date = Date()) {
        completedCaseIDs.insert(caseID)
        recordActivity(at: date)
    }

    mutating func recordDrillResult(drillID: String, isCorrect: Bool, at date: Date = Date()) {
        drillAttempts += 1
        if isCorrect {
            drillCorrect += 1
            solvedDrillIDs.insert(drillID)
        }
        recordActivity(at: date)
    }

    mutating func setNote(_ text: String, for lessonID: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            lessonNotes.removeValue(forKey: lessonID)
        } else {
            lessonNotes[lessonID] = text
        }
    }
}

struct StudyProgressBackup: Codable {
    private static let identifier = "de.klinikstart.study-progress"
    private static let currentVersion = 1

    private let format: String
    private let version: Int
    let progress: StudyProgress

    private enum CodingKeys: String, CodingKey {
        case format, version, progress
    }

    init(progress: StudyProgress) {
        format = Self.identifier
        version = Self.currentVersion
        self.progress = progress
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let progressDecoder: Decoder
        if container.contains(.format) || container.contains(.version) || container.contains(.progress) {
            guard try container.decodeIfPresent(String.self, forKey: .format) == Self.identifier else {
                throw BackupError.unrecognizedFormat
            }
            guard try container.decodeIfPresent(Int.self, forKey: .version) == Self.currentVersion else {
                throw BackupError.unsupportedVersion
            }
            progressDecoder = try container.superDecoder(forKey: .progress)
        } else {
            // KlinikStart 2.2.0 exported the progress fields directly.
            progressDecoder = decoder
        }

        let fields = try progressDecoder.container(keyedBy: StudyProgress.CodingKeys.self)
        let required: [StudyProgress.CodingKeys] = [
            .completedLessonIDs, .schedules, .activeDays, .dailyReviewCounts, .dailyCardGoal
        ]
        for field in required {
            guard fields.contains(field), try !fields.decodeNil(forKey: field) else {
                throw BackupError.unrecognizedFormat
            }
        }

        let progress = try StudyProgress(from: progressDecoder)
        guard (5...60).contains(progress.dailyCardGoal),
              progress.drillAttempts >= 0,
              (0...progress.drillAttempts).contains(progress.drillCorrect),
              progress.dailyReviewCounts.values.allSatisfy({ $0 >= 0 }) else {
            throw BackupError.invalidProgress
        }
        self.init(progress: progress)
    }

    private enum BackupError: LocalizedError {
        case unrecognizedFormat, unsupportedVersion, invalidProgress

        var errorDescription: String? {
            switch self {
            case .unrecognizedFormat: return "Die Datei ist kein Lernstand-Backup von KlinikStart."
            case .unsupportedVersion: return "Diese Version des Backup-Formats wird nicht unterstützt."
            case .invalidProgress: return "Das Backup enthält ungültige Lernstandswerte."
            }
        }
    }
}

struct StudyProgressStore {
    private static let key = "klinikstart-progress-v2"
    let defaults: UserDefaults

    func load() -> StudyProgress {
        guard let data = defaults.data(forKey: Self.key),
              let decoded = try? JSONDecoder().decode(StudyProgress.self, from: data) else {
            var initial = StudyProgress()
            initial.residencyStartDate = Calendar.current.date(byAdding: .day, value: 180, to: Date())
            return initial
        }
        return decoded
    }

    func save(_ progress: StudyProgress) {
        guard let data = try? JSONEncoder().encode(progress) else { return }
        defaults.set(data, forKey: Self.key)
    }

    func reset() {
        defaults.removeObject(forKey: Self.key)
    }
}
