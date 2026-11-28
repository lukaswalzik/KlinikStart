import SwiftUI
import UIKit

@main
struct AssistenzarztLernenApp: App {
    @StateObject private var model = StudyModel()

    var body: some Scene {
        WindowGroup {
            if let curriculum = model.curriculum {
                StudyTabs(model: model, curriculum: curriculum)
                    .tint(StudyColor.accent)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Lernplan konnte nicht geöffnet werden")
                        .font(.title2.bold())
                    Text("Schließe die App und öffne sie erneut. Wenn die Meldung wieder erscheint, prüfe das Paket oder den gespeicherten Lernstand.")
                        .foregroundStyle(.secondary)
                }
                .padding(24)
            }
        }
    }
}

final class StudyModel: ObservableObject {
    @Published private(set) var curriculum: Curriculum? = nil
    @Published private(set) var progress = LearningProgress()
    @Published private(set) var showsContentLoadError = false
    @Published var showsSaveError = false
    private let storage: ProgressStorage
    private let contentStorage: ContentPackStorage?
    private var bundledCurriculum: Curriculum?
    var bundledContent: [String: Lesson] { bundledCurriculum?.content ?? [:] }

    init() {
        let initialStorage = ProgressStorage(defaults: .standard)
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        let initialContentStorage = appSupport.map {
            ContentPackStorage(directory: $0.appendingPathComponent("Lerninhalte", isDirectory: true))
        }
        storage = initialStorage
        contentStorage = initialContentStorage
        do {
            guard let directory = Bundle.main.resourceURL?.appendingPathComponent("Content") else {
                return
            }
            let loadedCurriculum = try Curriculum(directory: directory)
            let savedProgress = try initialStorage.load()
            bundledCurriculum = loadedCurriculum
            do {
                curriculum = try initialContentStorage?.load() ?? loadedCurriculum
            } catch {
                curriculum = loadedCurriculum
                showsContentLoadError = true
            }
            progress = savedProgress
        } catch {
            curriculum = nil
        }
    }

    func importContent(from url: URL) throws -> Int {
        guard let curriculum, let contentStorage else { throw ContentError.storageUnavailable }

        let hasAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasAccess { url.stopAccessingSecurityScopedResource() }
        }

        let result = try contentStorage.install(Data(contentsOf: url), updating: curriculum)
        self.curriculum = result.curriculum
        showsContentLoadError = false
        return result.lessonCount
    }

    func installStarterContent() throws -> Int {
        guard let bundledCurriculum, let curriculum, let contentStorage else { throw ContentError.storageUnavailable }
        let result = try contentStorage.installStarter(bundledCurriculum, updating: curriculum)
        self.curriculum = result.curriculum
        showsContentLoadError = false
        return result.lessonCount
    }

    func bookmark(_ section: Int, for lessonID: String) {
        guard progress.sectionBookmarks?[lessonID] != section,
              !progress.completedLessonIDs.contains(lessonID) else { return }
        var updated = progress
        updated.bookmark(section, for: lessonID)
        save(updated)
    }

    func finishCase(_ lessonID: String) {
        guard progress.completedCases?.contains(lessonID) != true else { return }
        var updated = progress
        updated.finishCase(lessonID)
        save(updated)
    }

    func complete(_ lessonID: String) {
        guard let curriculum else { return }
        var updated = progress
        guard updated.complete(lessonID, in: curriculum) else { return }
        save(updated)
    }

    @discardableResult
    func rate(_ card: LessonCard, as rating: ReviewRating) -> Bool {
        var updated = progress
        guard updated.rate(card, as: rating, at: .now) else { return false }
        return save(updated)
    }

    @discardableResult
    private func save(_ updated: LearningProgress) -> Bool {
        do {
            try storage.save(updated)
            progress = updated
            return true
        } catch {
            showsSaveError = true
            return false
        }
    }
}

struct StudyTabs: View {
    @ObservedObject var model: StudyModel
    let curriculum: Curriculum
    @State private var tab: Tab = .today
    @State private var studySession: CardSession?

    enum Tab: Hashable {
        case today, path, cards, cases
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                TodayView(model: model, curriculum: curriculum) {
                    tab = .path
                } review: { cards in
                    showCards(cards)
                }
                .navigationDestination(for: String.self, destination: lessonDestination)
            }
            .tabItem { Label("Heute", systemImage: "sun.max") }
            .tag(Tab.today)

            NavigationStack {
                PathView(model: model, curriculum: curriculum)
                    .navigationDestination(for: String.self, destination: lessonDestination)
            }
            .tabItem { Label("Lernpfad", systemImage: "map") }
            .tag(Tab.path)

            NavigationStack {
                CardsView(model: model, curriculum: curriculum, onReview: showCards)
            }
            .tabItem { Label("Karten", systemImage: "rectangle.stack") }
            .tag(Tab.cards)

            NavigationStack {
                CasesView(model: model, curriculum: curriculum)
            }
            .tabItem { Label("Fälle", systemImage: "cross.case") }
            .tag(Tab.cases)
        }
        .sheet(item: $studySession) { session in
            NavigationStack {
                CardSessionView(model: model, session: session)
            }
        }
        .alert("Lernstand konnte nicht gespeichert werden", isPresented: $model.showsSaveError) {
            Button("OK", role: .cancel) {}
        }
    }

    private func showCards(_ cards: [LessonCard]) {
        guard !cards.isEmpty else { return }
        studySession = CardSession(cards: cards)
    }

    @ViewBuilder
    private func lessonDestination(_ lessonID: String) -> some View {
        if let reference = curriculum.lessons.first(where: { $0.id == lessonID }),
           let lesson = curriculum.content[lessonID] {
            LessonView(model: model, reference: reference, lesson: lesson, onReview: showCards)
                .id(lessonID)
        } else {
            Text("Diese Lektion ist noch nicht verfügbar.")
        }
    }
}

enum StudyColor {
    static let background = adaptive(0xF7F6EF, 0x111B19)
    static let panel = adaptive(0xFFFFFF, 0x1D2926)
    static let accent = adaptive(0x0F6655, 0x8BDDC3)
    static let hero = Color(uiColor: UIColor(rgb: 0x12594E))
    static let heroSecondary = Color(uiColor: UIColor(rgb: 0xBAE7D9))

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 255) / 255,
            green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255,
            alpha: 1
        )
    }
}

extension View {
    func studyPanel() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(StudyColor.panel, in: RoundedRectangle(cornerRadius: 18))
    }
}
