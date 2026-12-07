import SwiftUI

struct TodayView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle
    let onStartFlashcards: (String, [DeckCard]) -> Void
    let onStartQuickQuiz: () -> Void
    let onStartDrillMix: () -> Void
    let onStartCustomDrills: (String, [DiagnosticDrill]) -> Void
    let onStartDailyChallenge: () -> Void
    let onStartPager: () -> Void
    let onOpenReference: () -> Void
    let onSwitchToCurriculum: () -> Void
    let onSwitchToCases: () -> Void

    private var completedLessons: Int {
        store.progress.completedLessonIDs.count
    }

    private var totalLessons: Int {
        bundle.allLessonSummaries.count
    }

    private var dueCards: [DeckCard] {
        store.progress.dueCards(in: bundle)
    }

    private var reviewsToday: Int {
        store.progress.reviewsToday()
    }

    private var dailyProgress: Double {
        guard store.progress.dailyCardGoal > 0 else { return 0 }
        return min(1.0, Double(reviewsToday) / Double(store.progress.dailyCardGoal))
    }

    private var weakSpots: [WeakSpot] {
        store.progress.weakSpots(in: bundle)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerStatusStrip
                dailyChallengeBanner
                nextLessonHeroCard
                dueFlashcardsCard
                quickToolsGrid
                if !weakSpots.isEmpty {
                    weakSpotRadarSection
                }
                activityHeatmapSection
                phaseProgressSection
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Theme.canvas)
        .navigationTitle("Heute")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 14) {
                    Button {
                        Haptics.light()
                        onOpenReference()
                    } label: {
                        Image(systemName: "book.closed.fill")
                            .font(.subheadline.weight(.semibold))
                            .accessibilityLabel("Kitteltasche öffnen")
                    }
                    NavigationLink {
                        SettingsView(store: store, bundle: bundle)
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.subheadline.weight(.semibold))
                            .accessibilityLabel("Einstellungen")
                    }
                }
            }
        }
    }

    // MARK: - Top Metrics Strip

    private var headerStatusStrip: some View {
        HStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    CircularProgressRing(
                        progress: dailyProgress,
                        lineWidth: 5,
                        color: dailyProgress >= 1.0 ? Theme.emerald : Theme.primary,
                        trackColor: Theme.border
                    )
                    .frame(width: 44, height: 44)
                    Text("\(reviewsToday)")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(Theme.textPrimary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Tagesziel")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Text("\(reviewsToday)/\(store.progress.dailyCardGoal) Karten")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.caption2)
                            .foregroundStyle(store.progress.currentStreak() > 0 ? Theme.orange : Theme.textMuted)
                        Text("\(store.progress.currentStreak()) Tage Serie")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Theme.border.opacity(0.8), lineWidth: 1)
                    )
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.primary)
                    Text("Klinikstart")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
                if let days = store.progress.daysUntilResidencyStart() {
                    Text(days == 0 ? "Heute!" : "\(days) T.")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(Theme.textPrimary)
                } else {
                    Text("6 Mon.")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                Text("\(completedLessons)/\(totalLessons) Lektionen")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(width: 118, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Theme.border.opacity(0.8), lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - 90-Second Daily Challenge Card

    private var dailyChallengeBanner: some View {
        let done = store.progress.isDailyChallengeDone()
        return Button {
            onStartDailyChallenge()
        } label: {
            HStack(spacing: 13) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(done ? Theme.emeraldTint : Theme.amberTint)
                        .frame(width: 44, height: 44)
                    Image(systemName: done ? "checkmark.seal.fill" : "bolt.circle.fill")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(done ? Theme.emerald : Theme.amber)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(done ? "Tages-Challenge gemeistert" : "90-Sek.-Tages-Challenge")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    Text(done ? "Stark! Morgen warten 3 neue Befunde & Fragen." : "1 blindes EKG · 1 BGA/Labor · 1 Klinik-Frage")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                Spacer(minLength: 4)

                Text(done ? "Nochmal" : "Start")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(done ? Theme.emerald : .white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(done ? Theme.emeraldTint : Theme.amber, in: Capsule())
            }
            .clinicalCard(padding: 14, cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Hero Next Lesson Card

    private var nextLessonHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let next = store.progress.nextRecommendedLesson(in: bundle) {
                let phase = bundle.phase(for: next.id)
                HStack {
                    if let phase {
                        Text("PHASE \(phase.number) · \(phase.title.uppercased())")
                            .font(.caption2.weight(.bold))
                            .tracking(0.6)
                            .foregroundStyle(Color.white.opacity(0.82))
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                        Text("\(next.minutes) Min.")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.16), in: Capsule())
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(next.title)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text(next.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.86))
                }

                HStack(spacing: 12) {
                    NavigationLink(value: next.id) {
                        HStack(spacing: 6) {
                            Text("Lektion starten")
                                .font(.subheadline.weight(.bold))
                            Image(systemName: "arrow.right")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(Theme.primaryDeep)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(.white, in: Capsule())
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(Int(round(Double(completedLessons) / Double(max(1, totalLessons)) * 100)))%")
                            .font(.headline.weight(.bold).monospacedDigit())
                            .foregroundStyle(.white)
                        Text("Gesamtplan")
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title)
                        .foregroundStyle(Color(hex: 0x6EE7B7))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Alle 36 Lektionen gemeistert!")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                        Text("Halte dein Wissen jetzt mit Karteikarten, Pager und Dienstfällen frisch.")
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                }
                Button {
                    onSwitchToCurriculum()
                } label: {
                    Text("Lehrplan durchsuchen")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.primaryDeep)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(.white, in: Capsule())
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Theme.primaryMid, Theme.primaryDeep],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .shadow(color: Theme.primaryDeep.opacity(0.24), radius: 14, x: 0, y: 8)
    }

    // MARK: - Spaced Repetition Queue Card

    private var dueFlashcardsCard: some View {
        let count = dueCards.count
        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(count > 0 ? Theme.cobaltTint : Theme.emeraldTint)
                    .frame(width: 48, height: 48)
                Image(systemName: count > 0 ? "rectangle.stack.badge.play.fill" : "checkmark.circle.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(count > 0 ? Theme.cobalt : Theme.emerald)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Tägliche Karteikarten")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                if count > 0 {
                    Text(count == 1 ? "1 Karte zur Wiederholung fällig" : "\(count) Karten zur Wiederholung fällig")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    Text(completedLessons == 0
                         ? "Starte direkt mit den Basics oder übe frei im Karten-Tab."
                         : "Alles abgefragt – du bist voll im Plan!")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Spacer(minLength: 4)

            if count > 0 {
                Button {
                    onStartFlashcards("Fällige Karten", Array(dueCards.prefix(25)))
                } label: {
                    Text("Üben")
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.cobalt)
            } else {
                Button {
                    let sample = Array(bundle.allDeckCards.prefix(10))
                    onStartFlashcards("Basics-Warmup", sample)
                } label: {
                    Text("Warmup")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(Theme.primary)
            }
        }
        .clinicalCard(padding: 16)
    }

    // MARK: - Quick Tools Grid

    private var quickToolsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderLabel(title: "Schnellstart", icon: "bolt.fill")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                Button {
                    onStartPager()
                } label: {
                    QuickActionTile(
                        icon: "bell.badge.fill",
                        color: Theme.orange,
                        tint: Theme.orangeTint,
                        title: "Nachtdienst-Pager",
                        subtitle: "Triage (\(store.progress.completedPagerIDs.count)/\(bundle.pagerScenarios.count) gelöst)"
                    )
                }
                .buttonStyle(.plain)

                Button {
                    onStartDrillMix()
                } label: {
                    QuickActionTile(
                        icon: "waveform.path.ecg",
                        color: Theme.crimson,
                        tint: Theme.crimsonTint,
                        title: "Befund-Trainer",
                        subtitle: "EKG · BGA · Labor (\(store.progress.solvedDrillIDs.count)/\(bundle.drills.count))"
                    )
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.light()
                    onOpenReference()
                } label: {
                    QuickActionTile(
                        icon: "book.closed.fill",
                        color: Theme.primary,
                        tint: Theme.primaryTint,
                        title: "Kitteltasche",
                        subtitle: "Normwerte, Medis & 9 Rechner"
                    )
                }
                .buttonStyle(.plain)

                Button {
                    onStartQuickQuiz()
                } label: {
                    QuickActionTile(
                        icon: "checklist",
                        color: Theme.violet,
                        tint: Theme.violetTint,
                        title: "5-Min-Quiz",
                        subtitle: "5 gemischte Klinikfragen"
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Weak-Spot Radar Section

    private var weakSpotRadarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderLabel(
                title: "Schwachstellen-Radar",
                subtitle: "Automatisch erkannt aus verfehlten Befunden & Karten",
                icon: "scope"
            )

            VStack(spacing: 10) {
                ForEach(weakSpots) { spot in
                    switch spot.action {
                    case .missedDrills(let drills):
                        Button {
                            onStartCustomDrills("Schwachstellen-Befunde", drills)
                        } label: {
                            weakSpotRow(spot)
                        }
                        .buttonStyle(.plain)

                    case .trickyCards(let title, let cards):
                        Button {
                            onStartFlashcards(title, cards)
                        } label: {
                            weakSpotRow(spot)
                        }
                        .buttonStyle(.plain)

                    case .lessonReview(let lessonID):
                        NavigationLink(value: lessonID) {
                            weakSpotRow(spot)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func weakSpotRow(_ spot: WeakSpot) -> some View {
        HStack(spacing: 12) {
            Image(systemName: spot.icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.crimson)
                .frame(width: 36, height: 36)
                .background(Theme.crimsonTint, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(spot.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(spot.detail)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 4)

            CategoryPill(text: spot.badge, color: Theme.crimson, tint: Theme.crimsonTint)
        }
        .clinicalCard(padding: 14, cornerRadius: 16)
    }

    // MARK: - 4-Week Study Activity Heatmap

    private var activityHeatmapSection: some View {
        let days = store.progress.heatmapDays(count: 28)
        let activeCount = days.filter { $0.intensity > 0 }.count

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeaderLabel(
                    title: "Lern-Heatmap (4 Wochen)",
                    subtitle: "\(activeCount) von 28 Tagen aktiv",
                    icon: "square.grid.3x3.fill"
                )
            }

            VStack(alignment: .leading, spacing: 10) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(days) { day in
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(heatmapColor(for: day.intensity))
                            .frame(height: 24)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(day.isToday ? Theme.textPrimary.opacity(0.65) : Theme.border.opacity(0.35), lineWidth: day.isToday ? 1.5 : 0.7)
                            )
                    }
                }

                HStack(spacing: 6) {
                    Text("Weniger")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted)
                    ForEach(0...3, id: \.self) { level in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(heatmapColor(for: level))
                            .frame(width: 11, height: 11)
                    }
                    Text("Mehr")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted)
                    Spacer()
                    Text("Heute umrandet")
                        .font(.caption2)
                        .foregroundStyle(Theme.textMuted)
                }
            }
            .clinicalCard(padding: 15)
        }
    }

    private func heatmapColor(for intensity: Int) -> Color {
        switch intensity {
        case 0: return Theme.surfaceElevated
        case 1: return Theme.primary.opacity(0.32)
        case 2: return Theme.primary.opacity(0.64)
        default: return Theme.emerald
        }
    }

    // MARK: - Phase Mastery Overview

    private var phaseProgressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderLabel(
                title: "Dein 6-Monats-Fortschritt",
                subtitle: "Schritt für Schritt durch alle klinischen Kernbereiche",
                icon: "chart.bar.fill"
            )

            VStack(spacing: 12) {
                ForEach(bundle.phases) { phase in
                    let done = store.progress.completedCount(in: phase)
                    let total = phase.lessons.count
                    let ratio = store.progress.phaseProgress(for: phase)
                    let color = Theme.accent(named: phase.accent)

                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Image(systemName: phase.icon)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(color)
                                .frame(width: 22)
                            Text("\(phase.months) · \(phase.title)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(done)/\(total)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(done == total ? Theme.emerald : Theme.textSecondary)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Theme.border.opacity(0.65))
                                Capsule()
                                    .fill(color)
                                    .frame(width: max(ratio > 0 ? 8 : 0, geo.size.width * ratio))
                            }
                        }
                        .frame(height: 7)
                    }
                }
            }
            .clinicalCard(padding: 16)
        }
    }
}

private struct QuickActionTile: View {
    let icon: String
    let color: Color
    let tint: Color
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(tint, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.border.opacity(0.8), lineWidth: 1)
                )
        )
    }
}
