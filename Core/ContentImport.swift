import Foundation

struct ContentPack: Codable {
    static let supportedVersion = 1

    let formatVersion: Int
    let levels: [Level]?
    let lessons: [Lesson]

    static func decode(_ data: Data) throws -> ContentPack {
        guard let pack = try? JSONDecoder().decode(ContentPack.self, from: data) else {
            throw ContentError.invalidFile
        }
        guard pack.formatVersion == supportedVersion else {
            throw ContentError.unsupportedVersion(pack.formatVersion)
        }
        guard pack.levels != nil || !pack.lessons.isEmpty else {
            throw ContentError.emptyPack
        }
        guard Set(pack.lessons.map(\.id)).count == pack.lessons.count else {
            throw ContentError.duplicateLessons
        }
        return pack
    }
}

struct ContentPackStorage {
    let directory: URL

    private var file: URL {
        directory.appendingPathComponent("imported-content.json")
    }

    func load() throws -> Curriculum? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        let pack = try ContentPack.decode(Data(contentsOf: file))
        guard let levels = pack.levels else { throw ContentError.invalidManifest }
        return try Curriculum(levels: levels, includedLessons: pack.lessons)
    }

    func installStarter(_ bundledCurriculum: Curriculum, updating curriculum: Curriculum) throws -> (curriculum: Curriculum, lessonCount: Int) {
        // Add missing references while keeping custom levels and their relative order.
        var levels = curriculum.levels
        var known = Set(curriculum.lessons.map(\.id))
        for bundledLevel in bundledCurriculum.levels {
            let additions = bundledLevel.lessons.filter {
                bundledCurriculum.content[$0.id] != nil && known.insert($0.id).inserted
            }
            guard !additions.isEmpty else { continue }
            if let index = levels.firstIndex(where: { $0.id == bundledLevel.id }) {
                let current = levels[index]
                var refs = current.lessons
                for ref in additions {
                    let later = bundledLevel.lessons.drop(while: { $0.id != ref.id }).dropFirst()
                    let position = later.compactMap { next in refs.firstIndex { $0.id == next.id } }.first
                    refs.insert(ref, at: position ?? refs.endIndex)
                }
                levels[index] = Level(id: current.id, title: current.title, weeks: current.weeks, lessons: refs)
            } else {
                levels.append(Level(id: bundledLevel.id, title: bundledLevel.title,
                                    weeks: bundledLevel.weeks, lessons: additions))
            }
        }
        let pack = ContentPack(formatVersion: 1, levels: levels, lessons: Array(bundledCurriculum.content.values))
        return try install(JSONEncoder().encode(pack), updating: curriculum)
    }

    func install(_ data: Data, updating current: Curriculum) throws -> (curriculum: Curriculum, lessonCount: Int) {
        let pack = try ContentPack.decode(data)
        var lessons = current.content
        for lesson in pack.lessons {
            lessons[lesson.id] = lesson
        }

        let mergedLessons = lessons.values.sorted { $0.id < $1.id }
        let updated = try Curriculum(levels: pack.levels ?? current.levels, includedLessons: mergedLessons)
        let snapshot = ContentPack(
            formatVersion: ContentPack.supportedVersion,
            levels: updated.levels,
            lessons: mergedLessons
        )
        let encoded = try JSONEncoder().encode(snapshot)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try encoded.write(to: file, options: .atomic)
        return (updated, pack.lessons.count)
    }
}

enum ContentError: LocalizedError {
    case invalidFile
    case unsupportedVersion(Int)
    case emptyPack
    case invalidManifest
    case invalidLesson(String)
    case duplicateLessons
    case duplicateCard(String)
    case storageUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidFile:
            return "Wähle eine gültige JSON-Datei für Assistenzarzt Lernen."
        case .unsupportedVersion(let version):
            return "Diese App unterstützt das Inhaltsformat \(version) nicht."
        case .emptyPack:
            return "Die Datei enthält weder einen Lernplan noch Lektionen."
        case .invalidManifest:
            return "Der Lernplan ist leer oder enthält doppelte Kennungen."
        case .invalidLesson(let id):
            return "Die Lektion „\(id)“ fehlt im Lernplan oder enthält ungültige Angaben."
        case .duplicateLessons:
            return "Die Datei enthält mehrere Lektionen mit derselben Kennung."
        case .duplicateCard(let id):
            return "Die Kartenkennung „\(id)“ ist mehrfach vergeben."
        case .storageUnavailable:
            return "Der lokale Speicher für Lerninhalte ist gerade nicht verfügbar."
        }
    }
}
