import SwiftUI

@main
struct AssistenzarztLernenApp: App {
    @StateObject private var store = StudyStore()

    var body: some Scene {
        WindowGroup {
            if let bundle = store.bundle {
                MainTabView(store: store, bundle: bundle)
                    .tint(Theme.primary)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(Theme.amber)
                    Text("Lernpaket konnte nicht geladen werden")
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    if let error = store.loadError {
                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.canvas)
            }
        }
    }
}

// MARK: - Central App State

@MainActor
final class StudyStore: ObservableObject {
    @Published private(set) var bundle: CurriculumBundle? = nil
    @Published private(set) var loadError: String? = nil
    @Published private(set) var progress: StudyProgress

    private let progressStore: StudyProgressStore

    init() {
        let storage = StudyProgressStore(defaults: .standard)
        self.progressStore = storage
        self.progress = storage.load()
        loadBundledContent()
    }

    private func loadBundledContent() {
        guard let contentURL = Bundle.main.resourceURL?.appendingPathComponent("Content", isDirectory: true) else {
            loadError = "Der Ordner Content fehlt im App-Bundle."
            return
        }
        do {
            bundle = try CurriculumBundle.load(from: contentURL)
        } catch {
            loadError = error.localizedDescription
        }
    }

    func markLessonCompleted(_ lessonID: String) {
        progress.markLessonCompleted(lessonID)
        persist()
    }

    func recordQuizScore(lessonID: String, score: Int) {
        progress.recordQuizScore(lessonID: lessonID, score: score)
        persist()
    }

    func rateCard(_ cardID: String, as rating: CardRating) {
        progress.rateCard(cardID, as: rating)
        persist()
    }

    func toggleFlag(for cardID: String) {
        progress.toggleFlag(for: cardID)
        persist()
    }

    func markCaseCompleted(_ caseID: String) {
        progress.markCaseCompleted(caseID)
        persist()
    }

    func recordDrillResult(drillID: String, isCorrect: Bool) {
        progress.recordDrillResult(drillID: drillID, isCorrect: isCorrect)
        persist()
    }

    func recordPagerResult(scenarioID: String, priorityExact: Bool, phoneOrderCorrect: Bool) {
        progress.recordPagerResult(scenarioID: scenarioID, priorityExact: priorityExact, phoneOrderCorrect: phoneOrderCorrect)
        persist()
    }

    func markDailyChallengeCompleted(for dayKey: String) {
        progress.markDailyChallengeCompleted(for: dayKey)
        persist()
    }

    func setLessonNote(_ text: String, for lessonID: String) {
        progress.setNote(text, for: lessonID)
        persist()
    }

    func exportProgressData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(StudyProgressBackup(progress: progress))
    }

    func restoreProgress(_ backup: StudyProgressBackup) {
        progress = backup.progress
        persist()
    }

    func setResidencyStartDate(_ date: Date) {
        progress.residencyStartDate = date
        persist()
    }

    func setDailyCardGoal(_ goal: Int) {
        progress.dailyCardGoal = max(5, min(60, goal))
        persist()
    }

    func completeOnboarding(startDate: Date, dailyGoal: Int) {
        progress.residencyStartDate = startDate
        progress.dailyCardGoal = dailyGoal
        progress.hasSeenOnboarding = true
        persist()
    }

    func resetProgress() {
        progressStore.reset()
        var fresh = StudyProgress()
        fresh.hasSeenOnboarding = true
        fresh.residencyStartDate = progress.residencyStartDate ?? Calendar.current.date(byAdding: .day, value: 180, to: Date())
        progress = fresh
        persist()
    }

    private func persist() {
        progressStore.save(progress)
    }
}

// MARK: - Sheet Models & Main Tabs

struct FlashcardSessionConfig: Identifiable {
    let id = UUID()
    let title: String
    let cards: [DeckCard]
}

struct QuickQuizConfig: Identifiable {
    let id = UUID()
    let title: String
    let questions: [(lessonID: String, lessonTitle: String, question: QuizQuestion)]
}

struct MainTabView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @State private var selectedTab: AppTab = .today
    @State private var activeFlashcards: FlashcardSessionConfig? = nil
    @State private var activeQuickQuiz: QuickQuizConfig? = nil
    @State private var activeDrillSession: DrillSessionConfig? = nil
    @State private var activeDailyChallenge: DailyChallengeSessionConfig? = nil
    @State private var activePagerSession: PagerSessionConfig? = nil
    @State private var showReferenceSheet = false
    @State private var showOnboarding = false

    enum AppTab: Hashable {
        case today, curriculum, cards, cases
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TodayView(
                    store: store,
                    bundle: bundle,
                    onStartFlashcards: { title, cards in
                        startFlashcards(title: title, cards: cards)
                    },
                    onStartQuickQuiz: startQuickQuiz,
                    onStartDrillMix: startQuickDrillMix,
                    onStartCustomDrills: { title, drills in
                        guard !drills.isEmpty else { return }
                        Haptics.medium()
                        activeDrillSession = DrillSessionConfig(title: title, drills: drills)
                    },
                    onStartDailyChallenge: startDailyChallenge,
                    onStartPager: startRandomPager,
                    onOpenReference: { showReferenceSheet = true },
                    onSwitchToCurriculum: { selectedTab = .curriculum },
                    onSwitchToCases: { selectedTab = .cases }
                )
                .navigationDestination(for: String.self) { lessonID in
                    lessonDestination(lessonID)
                }
            }
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarBackground(Theme.surface, for: .tabBar)
            .tabItem {
                Label("Heute", systemImage: "sun.max.fill")
            }
            .tag(AppTab.today)

            NavigationStack {
                CurriculumView(store: store, bundle: bundle)
                    .navigationDestination(for: String.self) { lessonID in
                        lessonDestination(lessonID)
                    }
            }
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarBackground(Theme.surface, for: .tabBar)
            .tabItem {
                Label("Lehrplan", systemImage: "list.bullet.clipboard.fill")
            }
            .tag(AppTab.curriculum)

            NavigationStack {
                FlashcardsView(store: store, bundle: bundle) { title, cards in
                    startFlashcards(title: title, cards: cards)
                }
            }
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarBackground(Theme.surface, for: .tabBar)
            .tabItem {
                Label("Karten", systemImage: "rectangle.stack.fill")
            }
            .tag(AppTab.cards)

            NavigationStack {
                CasesView(store: store, bundle: bundle)
            }
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarBackground(Theme.surface, for: .tabBar)
            .tabItem {
                Label("Klinik", systemImage: "stethoscope")
            }
            .tag(AppTab.cases)
        }
        .sheet(item: $activeFlashcards) { config in
            NavigationStack {
                FlashcardSessionView(store: store, config: config)
            }
        }
        .sheet(item: $activeQuickQuiz) { config in
            NavigationStack {
                QuickQuizSessionView(store: store, config: config)
            }
        }
        .sheet(item: $activeDrillSession) { config in
            NavigationStack {
                DrillSessionView(store: store, config: config)
            }
        }
        .sheet(item: $activeDailyChallenge) { config in
            NavigationStack {
                DailyChallengeSessionView(store: store, pack: config.pack)
            }
        }
        .sheet(item: $activePagerSession) { config in
            NavigationStack {
                PagerChallengePlayerView(store: store, scenario: config.scenario, useTimer: config.useTimer)
            }
        }
        .sheet(isPresented: $showReferenceSheet) {
            NavigationStack {
                ReferenceView(categories: bundle.referenceCategories)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Fertig") { showReferenceSheet = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $showOnboarding) {
            WelcomeOnboardingSheet(store: store, bundle: bundle)
                .interactiveDismissDisabled()
        }
        .onAppear {
            if !store.progress.hasSeenOnboarding {
                showOnboarding = true
            }
        }
    }

    private func startFlashcards(title: String, cards: [DeckCard]) {
        guard !cards.isEmpty else { return }
        Haptics.light()
        activeFlashcards = FlashcardSessionConfig(title: title, cards: cards)
    }

    private func startQuickDrillMix() {
        let unsolved = bundle.drills.filter { !store.progress.solvedDrillIDs.contains($0.id) }
        let pool = unsolved.count >= 6 ? unsolved : bundle.drills
        let picked = Array(pool.shuffled().prefix(6))
        guard !picked.isEmpty else { return }
        Haptics.medium()
        activeDrillSession = DrillSessionConfig(title: "Befund-Schnelltrainer", drills: picked)
    }

    private func startDailyChallenge() {
        guard let pack = StudyProgress.dailyChallenge(in: bundle) else { return }
        Haptics.medium()
        activeDailyChallenge = DailyChallengeSessionConfig(pack: pack)
    }

    private func startRandomPager() {
        let unsolved = bundle.pagerScenarios.filter { !store.progress.completedPagerIDs.contains($0.id) }
        let pool = unsolved.isEmpty ? bundle.pagerScenarios : unsolved
        guard let pick = pool.randomElement() else { return }
        Haptics.warning()
        activePagerSession = PagerSessionConfig(scenario: pick, useTimer: true)
    }

    private func startQuickQuiz() {
        let completedSet = store.progress.completedLessonIDs
        let pool: [(lessonID: String, lessonTitle: String, question: QuizQuestion)]
        if completedSet.count >= 2 {
            let preferred = bundle.allQuestions.filter { completedSet.contains($0.lessonID) }
            pool = preferred.count >= 5 ? preferred : bundle.allQuestions
        } else {
            pool = bundle.allQuestions
        }
        let picked = Array(pool.shuffled().prefix(5))
        guard !picked.isEmpty else { return }
        Haptics.light()
        activeQuickQuiz = QuickQuizConfig(title: "Tages-Schnellcheck (5 Fragen)", questions: picked)
    }

    @ViewBuilder
    private func lessonDestination(_ lessonID: String) -> some View {
        if let summary = bundle.allLessonSummaries.first(where: { $0.id == lessonID }),
           let lesson = bundle.lessonsByID[lessonID] {
            LessonView(
                store: store,
                bundle: bundle,
                summary: summary,
                lesson: lesson,
                onStartFlashcards: { title, cards in
                    startFlashcards(title: title, cards: cards)
                }
            )
            .id(lessonID)
        } else {
            EmptyStateBox(
                icon: "doc.text.magnifyingglass",
                title: "Lektion nicht gefunden",
                message: "Diese Lektion konnte im Lernpaket nicht gefunden werden."
            )
            .padding(20)
        }
    }
}

// MARK: - Compact First-Launch Setup Sheet

private struct WelcomeOnboardingSheet: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle
    @Environment(\.dismiss) private var dismiss

    @State private var targetDate: Date = Calendar.current.date(byAdding: .day, value: 180, to: Date()) ?? Date()
    @State private var dailyGoal: Int = 15

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        CategoryPill(text: "6-MONATS-KLINIKSTART", color: Theme.primary, tint: Theme.primaryTint, icon: "sparkles")
                        Text("Sicher in die\nAssistenzarztzeit")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Wiederhole Schritt für Schritt die klinisch wichtigsten Grundlagen – von EKG, Blutbild & Labor bis zu Notaufnahme, Pharmakologie und Nachtdienst.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        OnboardingHighlightRow(icon: "waveform.path.ecg", color: Theme.primary, title: "\(bundle.allLessonSummaries.count) kompakte Klinik-Lektionen", subtitle: "Keine Grundbiologie, keine Nischen-OPs – nur klinisch relevantes Wissen mit Red Flags.")
                        OnboardingHighlightRow(icon: "rectangle.stack.fill", color: Theme.cobalt, title: "Smarte Karteikarten (SM-2)", subtitle: "Täglich ein paar Minuten aktive Abfrage statt passivem Lesen.")
                        OnboardingHighlightRow(icon: "stethoscope", color: Theme.crimson, title: "Interaktive Dienstfälle & KI-Trainer", subtitle: "\(bundle.cases.count) Offline-Fälle mit EKG/Labor-Monitor plus optionalem Mistral-Fallsimulator.")
                    }
                    .clinicalCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Dein Ziel einstellen")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)

                        DatePicker(
                            "Geplanter Klinikstart",
                            selection: $targetDate,
                            in: Date()...,
                            displayedComponents: .date
                        )
                        .font(.subheadline.weight(.medium))

                        Divider()

                        Stepper(value: $dailyGoal, in: 5...50, step: 5) {
                            HStack {
                                Text("Tagesziel Karteikarten")
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Text("\(dailyGoal) Karten")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.primary)
                            }
                        }
                    }
                    .clinicalCard()

                    Button {
                        Haptics.success()
                        store.completeOnboarding(startDate: targetDate, dailyGoal: dailyGoal)
                        dismiss()
                    } label: {
                        Text("Lernplan starten")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.primary)
                }
                .padding(22)
            }
            .background(Theme.canvas)
            .navigationBarHidden(true)
        }
    }
}

private struct OnboardingHighlightRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}
