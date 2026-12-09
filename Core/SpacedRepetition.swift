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

// MARK: - Heatmap, Weak-Spot Radar & Daily Challenge Models

struct HeatmapDay: Identifiable, Hashable {
    let dayKey: String
    let date: Date
    let intensity: Int // 0...3
    let isToday: Bool

    var id: String { dayKey }
}

struct WeakSpot: Identifiable {
    enum ActionKind {
        case missedDrills([DiagnosticDrill])
        case trickyCards(String, [DeckCard])
        case lessonReview(String)
    }

    let id: String
    let title: String
    let detail: String
    let badge: String
    let icon: String
    let action: ActionKind
}

struct DailyChallengeSession {
    private(set) var step = 0
    private(set) var chosenOption: Int?
    private(set) var correctCount = 0

    mutating func answer(_ index: Int, correctIndex: Int, at expectedStep: Int) -> Bool {
        guard step == expectedStep, step < 3, chosenOption == nil else { return false }
        chosenOption = index
        if index == correctIndex { correctCount += 1 }
        return true
    }

    mutating func advance() -> Bool {
        guard step < 3, chosenOption != nil else { return false }
        chosenOption = nil
        step += 1
        return step == 3
    }
}

struct PagerSessionState {
    private(set) var selectedPhoneOrder: Int?
    private var deadline: ContinuousClock.Instant?
    private(set) var remainingSeconds = 90

    mutating func start(at now: ContinuousClock.Instant = .now) {
        guard deadline == nil else { return }
        deadline = now.advanced(by: .seconds(90))
    }

    mutating func update(at now: ContinuousClock.Instant = .now) {
        guard selectedPhoneOrder == nil, remainingSeconds > 0, let deadline else { return }
        let remaining = now.duration(to: deadline)
        guard remaining > .zero else { remainingSeconds = 0; return }
        let parts = remaining.components
        remainingSeconds = min(90, Int(parts.seconds) + (parts.attoseconds > 0 ? 1 : 0))
    }

    mutating func submit(_ index: Int, at now: ContinuousClock.Instant = .now) -> Bool {
        guard selectedPhoneOrder == nil else { return false }
        update(at: now)
        selectedPhoneOrder = index
        return true
    }
}

struct DailyChallengePack {
    let dayKey: String
    let ecgDrill: DiagnosticDrill
    let labOrBGADrill: DiagnosticDrill
    let quizLessonTitle: String
    let quizQuestion: QuizQuestion
}

// MARK: - User Study Progress (Backward-compatible across v2.0 → v2.3)

struct StudyProgress: Codable {
    var completedLessonIDs: Set<String> = []
    var completedCaseIDs: Set<String> = []
    var solvedDrillIDs: Set<String> = []
    var missedDrillIDs: Set<String> = []
    var drillAttempts: Int = 0
    var drillCorrect: Int = 0
    var completedPagerIDs: Set<String> = []
    var pagerAttempts: Int = 0
    var pagerPerfectCount: Int = 0
    var completedDailyChallenges: Set<String> = []
    var quizBestScores: [String: Int] = [:]
    var schedules: [String: CardSchedule] = [:]
    var flaggedCardIDs: Set<String> = []
    var lessonNotes: [String: String] = [:]
    var activeDays: Set<String> = []
    var dailyReviewCounts: [String: Int] = [:]
    var dailyActivityCounts: [String: Int] = [:]
    var dailyCardGoal: Int = 15
    var residencyStartDate: Date? = nil
    var hasSeenOnboarding: Bool = false

    enum CodingKeys: String, CodingKey {
        case completedLessonIDs
        case completedCaseIDs
        case solvedDrillIDs
        case missedDrillIDs
        case drillAttempts
        case drillCorrect
        case completedPagerIDs
        case pagerAttempts
        case pagerPerfectCount
        case completedDailyChallenges
        case quizBestScores
        case schedules
        case flaggedCardIDs
        case lessonNotes
        case activeDays
        case dailyReviewCounts
        case dailyActivityCounts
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
        missedDrillIDs = try c.decodeIfPresent(Set<String>.self, forKey: .missedDrillIDs) ?? []
        drillAttempts = try c.decodeIfPresent(Int.self, forKey: .drillAttempts) ?? 0
        drillCorrect = try c.decodeIfPresent(Int.self, forKey: .drillCorrect) ?? 0
        completedPagerIDs = try c.decodeIfPresent(Set<String>.self, forKey: .completedPagerIDs) ?? []
        pagerAttempts = try c.decodeIfPresent(Int.self, forKey: .pagerAttempts) ?? 0
        pagerPerfectCount = try c.decodeIfPresent(Int.self, forKey: .pagerPerfectCount) ?? 0
        completedDailyChallenges = try c.decodeIfPresent(Set<String>.self, forKey: .completedDailyChallenges) ?? []
        quizBestScores = try c.decodeIfPresent([String: Int].self, forKey: .quizBestScores) ?? [:]
        schedules = try c.decodeIfPresent([String: CardSchedule].self, forKey: .schedules) ?? [:]
        flaggedCardIDs = try c.decodeIfPresent(Set<String>.self, forKey: .flaggedCardIDs) ?? []
        lessonNotes = try c.decodeIfPresent([String: String].self, forKey: .lessonNotes) ?? [:]
        activeDays = try c.decodeIfPresent(Set<String>.self, forKey: .activeDays) ?? []
        dailyReviewCounts = try c.decodeIfPresent([String: Int].self, forKey: .dailyReviewCounts) ?? [:]
        dailyActivityCounts = try c.decodeIfPresent([String: Int].self, forKey: .dailyActivityCounts) ?? [:]
        dailyCardGoal = try c.decodeIfPresent(Int.self, forKey: .dailyCardGoal) ?? 15
        residencyStartDate = try c.decodeIfPresent(Date.self, forKey: .residencyStartDate)
        hasSeenOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasSeenOnboarding) ?? false
    }

    // MARK: Day Formatting & Heatmap

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    mutating func recordActivity(at date: Date = Date(), reviewedCards: Int = 0, weight: Int = 1) {
        let key = Self.dayKey(for: date)
        activeDays.insert(key)
        dailyActivityCounts[key, default: dailyReviewCounts[key] ?? 0] += max(1, weight)
        if reviewedCards > 0 {
            dailyReviewCounts[key, default: 0] += reviewedCards
        }
    }

    func reviewsToday(at date: Date = Date()) -> Int {
        dailyReviewCounts[Self.dayKey(for: date)] ?? 0
    }

    func isDailyChallengeDone(at date: Date = Date()) -> Bool {
        completedDailyChallenges.contains(Self.dayKey(for: date))
    }

    func heatmapDays(endingAt date: Date = Date(), count: Int = 28, calendar: Calendar = .current) -> [HeatmapDay] {
        guard count > 0 else { return [] }
        let todayStart = calendar.startOfDay(for: date)
        let todayKey = Self.dayKey(for: todayStart, calendar: calendar)
        var result: [HeatmapDay] = []
        for offset in stride(from: count - 1, through: 0, by: -1) {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: todayStart) else { continue }
            let key = Self.dayKey(for: d, calendar: calendar)
            // Since 2.3 each review is already included in the activity weight.
            let score = dailyActivityCounts[key] ?? dailyReviewCounts[key] ?? 0
            let active = activeDays.contains(key)
            let intensity: Int
            if !active && score == 0 {
                intensity = 0
            } else if score >= 15 {
                intensity = 3
            } else if score >= 5 {
                intensity = 2
            } else {
                intensity = 1
            }
            result.append(HeatmapDay(dayKey: key, date: d, intensity: intensity, isToday: key == todayKey))
        }
        return result
    }

    func activeDaysInLast28(at date: Date = Date(), calendar: Calendar = .current) -> Int {
        heatmapDays(endingAt: date, count: 28, calendar: calendar).filter { $0.intensity > 0 }.count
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

    // MARK: Weak-Spot Radar & Deterministic Daily Challenge

    func weakSpots(in bundle: CurriculumBundle) -> [WeakSpot] {
        var spots: [WeakSpot] = []

        // 1. Missed diagnostic drills
        let missedDrills = bundle.drills.filter { missedDrillIDs.contains($0.id) }
        if !missedDrills.isEmpty {
            spots.append(
                WeakSpot(
                    id: "weak-drills",
                    title: "Verfehlte Befunde wiederholen",
                    detail: "\(missedDrills.count) EKG-/BGA-/Labor-Befund\(missedDrills.count == 1 ? "" : "e") zuletzt daneben gelegen",
                    badge: "\(missedDrills.count) offen",
                    icon: "waveform.path.ecg",
                    action: .missedDrills(missedDrills)
                )
            )
        }

        // 2. Tricky flashcards (lapsed or low ease factor)
        let trickyCards = bundle.allDeckCards.filter { item in
            guard let s = schedules[item.id] else { return false }
            return s.lapses >= 1 || s.easeFactor < 2.2
        }
        if !trickyCards.isEmpty {
            spots.append(
                WeakSpot(
                    id: "weak-cards",
                    title: "Wackelige Karteikarten festigen",
                    detail: "\(trickyCards.count) Karte\(trickyCards.count == 1 ? "" : "n") häufiger mit „Nochmal“ oder „Schwer“ bewertet",
                    badge: "\(trickyCards.count) Karten",
                    icon: "rectangle.stack.fill",
                    action: .trickyCards("Schwachstellen-Karten", trickyCards)
                )
            )
        }

        // 3. Lessons where quiz wasn't aced yet
        for summary in bundle.allLessonSummaries {
            guard let score = quizBestScores[summary.id],
                  let total = bundle.lessonsByID[summary.id]?.questions.count,
                  score < total else { continue }
            spots.append(
                WeakSpot(
                    id: "weak-lesson-\(summary.id)",
                    title: summary.title,
                    detail: "Quiz-Bestwert bisher \(score)/\(total) – kurz auffrischen",
                    badge: "\(score)/\(total)",
                    icon: "checklist",
                    action: .lessonReview(summary.id)
                )
            )
            if spots.count >= 3 { break }
        }

        return Array(spots.prefix(3))
    }

    static func dailyChallenge(in bundle: CurriculumBundle, for date: Date = Date()) -> DailyChallengePack? {
        let key = dayKey(for: date)
        let ecgs = bundle.drills(for: .ecg)
        let labOrBGA = bundle.drills.filter { $0.modality == .bga || $0.modality == .lab }
        let questions = bundle.allQuestions
        guard !ecgs.isEmpty, !labOrBGA.isEmpty, !questions.isEmpty else { return nil }

        // Deterministic stable hash from yyyy-MM-dd
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in key.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1_099_511_628_211
        }

        let ecgIdx = Int(hash % UInt64(ecgs.count))
        let labIdx = Int((hash >> 11) % UInt64(labOrBGA.count))
        let qIdx = Int((hash >> 23) % UInt64(questions.count))
        let pickedQ = questions[qIdx]

        return DailyChallengePack(
            dayKey: key,
            ecgDrill: ecgs[ecgIdx],
            labOrBGADrill: labOrBGA[labIdx],
            quizLessonTitle: pickedQ.lessonTitle,
            quizQuestion: pickedQ.question
        )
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
        recordActivity(at: date, weight: 4)
    }

    mutating func recordQuizScore(lessonID: String, score: Int, at date: Date = Date()) {
        let prev = quizBestScores[lessonID] ?? 0
        if score > prev {
            quizBestScores[lessonID] = score
        }
        recordActivity(at: date, weight: 2)
    }

    mutating func rateCard(_ cardID: String, as rating: CardRating, at date: Date = Date()) {
        schedules[cardID] = CardSchedule.next(after: rating, previous: schedules[cardID], at: date)
        recordActivity(at: date, reviewedCards: 1, weight: 1)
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
        recordActivity(at: date, weight: 4)
    }

    mutating func recordDrillResult(drillID: String, isCorrect: Bool, at date: Date = Date()) {
        drillAttempts += 1
        if isCorrect {
            drillCorrect += 1
            solvedDrillIDs.insert(drillID)
            missedDrillIDs.remove(drillID)
        } else {
            missedDrillIDs.insert(drillID)
        }
        recordActivity(at: date, weight: 1)
    }

    mutating func recordPagerResult(scenarioID: String, priorityExact: Bool, phoneOrderCorrect: Bool, at date: Date = Date()) {
        pagerAttempts += 1
        if priorityExact && phoneOrderCorrect {
            pagerPerfectCount += 1
        }
        if priorityExact || phoneOrderCorrect {
            completedPagerIDs.insert(scenarioID)
        }
        recordActivity(at: date, weight: 3)
    }

    mutating func markDailyChallengeCompleted(for dayKey: String, at date: Date = Date()) {
        guard completedDailyChallenges.insert(dayKey).inserted else { return }
        recordActivity(at: date, weight: 3)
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

        let optionalFields: [StudyProgress.CodingKeys] = [
            .completedPagerIDs, .pagerAttempts, .pagerPerfectCount, .missedDrillIDs,
            .completedDailyChallenges, .dailyActivityCounts
        ]
        for field in optionalFields where fields.contains(field) {
            if try fields.decodeNil(forKey: field) { throw BackupError.invalidProgress }
        }
        let progress = try StudyProgress(from: progressDecoder)
        guard (5...60).contains(progress.dailyCardGoal),
              Self.validCounter(progress.drillAttempts),
              (0...progress.drillAttempts).contains(progress.drillCorrect),
              Self.validCounter(progress.pagerAttempts),
              (0...progress.pagerAttempts).contains(progress.pagerPerfectCount),
              progress.completedPagerIDs.count <= progress.pagerAttempts,
              progress.pagerPerfectCount == 0 || !progress.completedPagerIDs.isEmpty,
              progress.missedDrillIDs.count <= progress.drillAttempts - progress.drillCorrect,
              progress.completedPagerIDs.allSatisfy(Self.validID),
              progress.missedDrillIDs.allSatisfy(Self.validID),
              progress.completedDailyChallenges.allSatisfy(Self.validDay),
              progress.dailyReviewCounts.keys.allSatisfy(Self.validDay),
              progress.dailyActivityCounts.keys.allSatisfy(Self.validDay),
              progress.dailyActivityCounts.values.allSatisfy(Self.validCounter),
              progress.dailyReviewCounts.values.allSatisfy(Self.validCounter),
              progress.schedules.values.allSatisfy({ schedule in
                  Self.validCounter(schedule.repetitions) && Self.validCounter(schedule.lapses) &&
                  (0...180).contains(schedule.intervalDays) && (1.3...3).contains(schedule.easeFactor)
              }) else {
            throw BackupError.invalidProgress
        }
        self.init(progress: progress)
    }

    private static func validCounter(_ value: Int) -> Bool {
        // Even a lifelong learning history fits here; leave headroom for future increments.
        (0...Int(Int32.max)).contains(value)
    }

    private static func validID(_ value: String) -> Bool {
        !value.isEmpty && !value.contains(where: { $0.isWhitespace })
    }

    private static func validDay(_ key: String) -> Bool {
        guard key.utf8.count == 10 else { return false }
        let parts = key.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]),
              let day = Int(parts[2]), year > 0 else { return false }
        // dayKey used the device calendar in earlier exports.
        return [Calendar(identifier: .gregorian), Calendar.current].contains { calendar in
            guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else { return false }
            return StudyProgress.dayKey(for: date, calendar: calendar) == key
        }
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
