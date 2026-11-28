import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fatalError(message)
    }
}

guard CommandLine.arguments.count == 3 else {
    fatalError("Pass the Content directory and the example content pack.")
}

let curriculum = try Curriculum(directory: URL(fileURLWithPath: CommandLine.arguments[1]))
let sampleID = "cbc-basic"
let now = Date(timeIntervalSince1970: 1_800_000_000)

var progress = LearningProgress()
require(curriculum.levels.count == 24 && curriculum.lessons.count == 118, "The plan spans 24 weeks including two review weeks.")
require(progress.nextLesson(in: curriculum)?.id == "ery-basics", "The path starts with erythrocytes.")
require(progress.unlockedCards(in: curriculum).isEmpty, "New cards start locked.")
require(!progress.complete("unknown-lesson", in: curriculum), "Unknown lessons cannot be completed.")

let sample = curriculum.content[sampleID]!
let originalCardIDs: Set<String> = [
    "cbc-basic-hb", "cbc-basic-hct", "cbc-basic-mcv", "cbc-basic-mch",
    "cbc-basic-lineages", "cbc-basic-differential", "cbc-basic-microcytic"
]
require(originalCardIDs.isSubset(of: Set(sample.cards.map(\.id))),
        "A content update must preserve the existing CBC review history.")
let sampleCardCount = sample.cards.count
let firstCard = LessonCard(lessonID: sampleID, card: sample.cards.first { $0.id == "cbc-basic-hb" }!)
require(!progress.rate(firstCard, as: .good, at: now), "Locked cards cannot be reviewed.")
require(progress.complete(sampleID, in: curriculum), "The CBC lesson is available.")
require(!progress.complete(sampleID, in: curriculum), "Completing a lesson twice cannot raise progress.")
require(progress.completedCount(in: curriculum.lessons) == 1, "Completion contributes one unit.")
require(progress.nextLesson(in: curriculum)?.id == "ery-basics", "An earlier unfinished lesson remains available.")
require(progress.unlockedCards(in: curriculum).count == sampleCardCount,
        "Only cards for the completed CBC lesson are unlocked.")
require(progress.dueCards(in: curriculum, at: now).count == sampleCardCount,
        "New cards are immediately due.")

require(progress.rate(firstCard, as: .again, at: now), "Unlocked cards accept ratings.")
require(!progress.dueCards(in: curriculum, at: now.addingTimeInterval(599)).contains { $0.id == firstCard.id },
        "Again must postpone the card for ten minutes.")
require(progress.dueCards(in: curriculum, at: now.addingTimeInterval(600)).contains { $0.id == firstCard.id },
        "The card is due at its scheduled time.")
require(progress.rate(firstCard, as: .good, at: now), "The card accepts another rating.")

let suiteName = "assistenzarztlernen-tests-" + UUID().uuidString
let defaults = UserDefaults(suiteName: suiteName)!
defer { defaults.removePersistentDomain(forName: suiteName) }
let storage = ProgressStorage(defaults: defaults)
try storage.save(progress)

let restored = try ProgressStorage(defaults: UserDefaults(suiteName: suiteName)!).load()
require(restored.completedCount(in: curriculum.lessons) == 1, "Lesson completion survives a restart.")
require(restored.unlockedCards(in: curriculum).count == sampleCardCount,
        "Cards remain unlocked after a restart.")
require(restored.dueCards(in: curriculum, at: now).count == sampleCardCount - 1,
        "Card schedule survives a restart.")
require(restored.dueCards(in: curriculum, at: now.addingTimeInterval(3 * 86_400)).count == sampleCardCount,
        "A new card rated Good is due after three days.")
print("Lernpfad, Freischaltung, Terminierung und Speicherung geprüft.")

let importDirectory = FileManager.default.temporaryDirectory
    .appendingPathComponent("assistenzarzt-import-\(UUID().uuidString)", isDirectory: true)
defer { try? FileManager.default.removeItem(at: importDirectory) }
let importStorage = ContentPackStorage(directory: importDirectory)
let encoder = JSONEncoder()

let firstLaunch = try importStorage.load()
require(firstLaunch == nil, "A fresh install uses the bundled content.")

let exampleFile = URL(fileURLWithPath: CommandLine.arguments[2])
let example = try importStorage.install(Data(contentsOf: exampleFile), updating: curriculum)
require(example.lessonCount == curriculum.content.count, "The distributed pack is readable.")
require(example.curriculum.lessons.map(\.id) == curriculum.lessons.map(\.id),
        "The distributed pack contains the bundled plan in the same order.")

let styledSection = sample.sections.first { $0.blocks?.contains { $0.kind == .table } == true }!
let legacyJSON = try JSONEncoder().encode(Lesson.Section(title: styledSection.title, body: styledSection.body))
let legacySection = try JSONDecoder().decode(Lesson.Section.self, from: legacyJSON)
require(legacySection.blocks == nil, "Older content can be decoded without layout data.")
require(legacySection.presentation(from: sample.sections)?.count == styledSection.blocks?.count,
        "An existing import receives the bundled layout for identical text.")
let customSection = Lesson.Section(title: styledSection.title, body: "Individually updated text")
require(customSection.presentation(from: sample.sections) == nil,
        "Individually changed text keeps its own presentation.")
require(example.curriculum.content[sampleID]?.sections.contains { section in
    section.blocks?.contains { $0.kind == .disclosure } == true
} == true, "Formatted practice content survives an import.")

let testLesson = Lesson(
    id: "uti",
    objective: "Test lesson",
    sections: [.init(title: "Test", body: "Import fixture")],
    cards: [.init(id: "import-test-card", prompt: "Test question", answer: "Test answer")],
    questions: [],
    sources: []
)
let update = ContentPack(formatVersion: 1, levels: nil, lessons: [testLesson])
let imported = try importStorage.install(encoder.encode(update), updating: example.curriculum)
require(imported.lessonCount == 1 && imported.curriculum.content[testLesson.id] != nil,
        "A lesson-only pack makes a planned lesson available.")
require(imported.curriculum.content[sampleID]?.objective == sample.objective,
        "A lesson-only pack preserves the other lessons.")
require(restored.completedCount(in: imported.curriculum.lessons) == 1
        && restored.dueCards(in: imported.curriculum, at: now).count == sampleCardCount - 1,
        "Import preserves completed lessons and scheduled reviews.")

let originalLevel = curriculum.levels[0]
var changedLevels = curriculum.levels
changedLevels[0] = Level(
    id: originalLevel.id,
    title: "Updated test plan",
    weeks: originalLevel.weeks,
    lessons: originalLevel.lessons
)
let planOnly = ContentPack(formatVersion: 1, levels: changedLevels, lessons: [])
let updated = try importStorage.install(encoder.encode(planOnly), updating: imported.curriculum)
require(updated.lessonCount == 0 && updated.curriculum.levels.first?.title == changedLevels[0].title,
        "A plan-only pack can update the plan.")

let again = try importStorage.install(encoder.encode(update), updating: updated.curriculum)
require(again.curriculum.content.count == updated.curriculum.content.count,
        "Importing the same file twice replaces its lessons without duplicating them.")

let duplicate = ContentPack(formatVersion: 1, levels: nil, lessons: [testLesson, testLesson])
do {
    _ = try importStorage.install(encoder.encode(duplicate), updating: again.curriculum)
    fatalError("Expected the duplicate lesson to be rejected.")
} catch ContentError.duplicateLessons {
    // Duplicate input is rejected before merging.
}
let conflictingLesson = Lesson(
    id: "thyroid",
    objective: "Conflicting card",
    sections: testLesson.sections,
    cards: testLesson.cards,
    questions: [],
    sources: []
)
let conflict = ContentPack(formatVersion: 1, levels: nil, lessons: [conflictingLesson])
do {
    _ = try importStorage.install(encoder.encode(conflict), updating: again.curriculum)
    fatalError("Expected the card shared between two lessons to be rejected.")
} catch ContentError.duplicateCard(let id) {
    require(id == "import-test-card", "The collision identifies the duplicate card.")
}
let savedContent = try ContentPackStorage(directory: importDirectory).load()
require(savedContent?.levels.first?.title == changedLevels[0].title
        && savedContent?.content[testLesson.id]?.objective == testLesson.objective
        && savedContent?.content[conflictingLesson.id] == nil,
        "A rejected import leaves the previous snapshot available on restart.")
print("Inhaltsdatei, Teilimport, Lernplan, erneuter Import und Wiederherstellung geprüft.")

let importedCase = example.curriculum.content[sampleID]?.clinicalCase
require(importedCase?.findings.count == 2 && importedCase?.isValid == true,
        "The distributed clinical case survives JSON import.")
require(example.curriculum.content["paracetamol"]?.topic == "pharmacology",
        "Imported pharmacology lessons remain discoverable.")
let replaced = Lesson(id: sampleID, objective: "Neue Fassung", sections: sample.sections,
                      cards: sample.cards, questions: [], sources: [])
let replacement = ContentPack(formatVersion: 1, levels: nil, lessons: [replaced])
let revised = try importStorage.install(encoder.encode(replacement), updating: again.curriculum)
require(revised.curriculum.content[sampleID]?.clinicalCase == nil
        && restored.reviews[firstCard.id]?.dueAt == now.addingTimeInterval(3 * 86_400)
        && restored.unlockedCards(in: revised.curriculum).count == sampleCardCount,
        "A replacement can remove a case while stable card IDs retain their review history.")

let refreshed = try importStorage.installStarter(curriculum, updating: revised.curriculum)
require(refreshed.curriculum.content["uti"]?.objective == testLesson.objective
        && refreshed.curriculum.content[sampleID]?.clinicalCase != nil,
        "Refreshing the starter restores its case and keeps other imported lessons.")

require(curriculum.levels.prefix(5).allSatisfy { level in
    !level.lessons.isEmpty && level.lessons.allSatisfy { curriculum.content[$0.id] != nil }
}, "All topics in the first five weeks must be learnable.")
require(example.curriculum.levels.allSatisfy { $0.goal != nil && $0.practice != nil },
        "The import pack includes each week's outcome and practice.")
let customRef = LessonReference(id: "local-topic", title: "Eigene Lektion", minutes: 5)
let legacyLevel = Level(id: "labor-ekg", title: "Alter Plan", weeks: "1–3",
                        lessons: [customRef] + originalLevel.lessons)
let legacy = try Curriculum(levels: [legacyLevel], includedLessons: [sample])
let migrated = try importStorage.installStarter(curriculum, updating: legacy)
require(migrated.curriculum.levels.first?.id == originalLevel.id
        && migrated.curriculum.levels.last?.lessons.map(\.id) == [customRef.id]
        && migrated.curriculum.lessons.count == curriculum.lessons.count + 1,
        "A legacy snapshot adopts the weekly order and keeps additional imported topics.")

let oldProgressData = Data(#"{"completedLessonIDs":["ery-basics"],"reviews":{}}"#.utf8)
var resumed = try JSONDecoder().decode(LearningProgress.self, from: oldProgressData)
require(resumed.completedLessonIDs.contains("ery-basics"), "Older progress loads before bookmarks and cases exist.")
resumed.bookmark(1, for: sampleID)
resumed.finishCase(sampleID)
let reopened = try JSONDecoder().decode(LearningProgress.self, from: encoder.encode(resumed))
require(reopened.sectionBookmarks?[sampleID] == 1 && reopened.completedCases?.contains(sampleID) == true,
        "Bookmarks and case completion survive a restart.")
require(resumed.complete(sampleID, in: curriculum) && resumed.sectionBookmarks?[sampleID] == nil,
        "Completing the lesson clears its bookmark.")
let exercise = example.curriculum.content["cbc-differential"]!.questions[0].worksheet!
require(exercise.isValid && exercise.accepts("1,2") && exercise.accepts("1.20") && !exercise.accepts("12")
        && !exercise.accepts("NaN"), "Numeric answers handle German input and reject invalid or incorrect values.")
let route = example.curriculum.content["ery-basics"]!.questions.compactMap(\.worksheet).first { $0.order != nil }!
require(route.isValid && route.order == [2, 0, 1], "The first lesson includes the full transport sequence.")
require(example.curriculum.content.values.compactMap(\.clinicalCase).allSatisfy { $0.findings.first?.checkpoint?.isUsable == true },
        "Every bundled case includes an intermediate decision.")
