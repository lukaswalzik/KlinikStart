import SwiftUI
import Combine

struct PagerSessionConfig: Identifiable {
    let id = UUID()
    let scenario: PagerScenario
    let useTimer: Bool
}

// MARK: - Nachtdienst-Pager Hub (Embedded in Klinik Tab & Launchable from Heute)

struct PagerHubView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @State private var useTimer = true
    @State private var activeSession: PagerSessionConfig? = nil

    private var solvedCount: Int {
        bundle.pagerScenarios.filter { store.progress.completedPagerIDs.contains($0.id) }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard

                Toggle(isOn: $useTimer) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("90-Sekunden-Diensttimer")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Simuliert realistischen Zeitdruck bei parallelen Stations-Anrufen.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .tint(Theme.orange)
                .clinicalCard(padding: 15, cornerRadius: 18)

                SectionHeaderLabel(
                    title: "Alle \(bundle.pagerScenarios.count) Nachtdienst-Szenarien",
                    subtitle: "Tippe ein Szenario an oder starte oben einen zufälligen Piepser",
                    icon: "bell.badge.fill"
                )

                VStack(spacing: 12) {
                    ForEach(bundle.pagerScenarios) { scenario in
                        let isSolved = store.progress.completedPagerIDs.contains(scenario.id)
                        Button {
                            Haptics.warning()
                            activeSession = PagerSessionConfig(scenario: scenario, useTimer: useTimer)
                        } label: {
                            HStack(spacing: 13) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(isSolved ? Theme.emeraldTint : Theme.orangeTint)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: isSolved ? "checkmark.seal.fill" : "phone.fill")
                                        .font(.headline)
                                        .foregroundStyle(isSolved ? Theme.emerald : Theme.orange)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(scenario.shiftTime)
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(Theme.orange)
                                        Spacer()
                                        CategoryPill(text: scenario.difficulty, color: Theme.textSecondary, tint: Theme.surfaceElevated)
                                    }
                                    Text(scenario.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .multilineTextAlignment(.leading)
                                    Text("3 parallele Anrufe · Priorisierung + Telefon-Anordnung")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.textSecondary)
                                }

                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.textMuted)
                            }
                            .clinicalCard(padding: 15, cornerRadius: 18)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Theme.canvas)
        .sheet(item: $activeSession) { config in
            NavigationStack {
                PagerChallengePlayerView(store: store, scenario: config.scenario, useTimer: config.useTimer)
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                CategoryPill(text: "NACHTDIENST-PAGER · TRIAGE", color: .white, tint: Color.white.opacity(0.18), icon: "bell.badge.fill")
                Spacer()
                Text("\(solvedCount)/\(bundle.pagerScenarios.count) gelöst")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.86))
            }

            Text("3 Piepser gleichzeitig.\nWen siehst du zuerst?")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)

            Text("Trainiere souveräne Nachtdienst-Priorisierung: Ordne drei parallele Anrufe nach Dringlichkeit und gib der Pflege sofort die richtige telefonische Erstmaßnahme durch.")
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.86))

            Button {
                let unsolved = bundle.pagerScenarios.filter { !store.progress.completedPagerIDs.contains($0.id) }
                let pool = unsolved.isEmpty ? bundle.pagerScenarios : unsolved
                guard let pick = pool.randomElement() else { return }
                Haptics.warning()
                activeSession = PagerSessionConfig(scenario: pick, useTimer: useTimer)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bell.badge.fill")
                    Text("Zufälligen Nachtdienst-Piepser starten")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color(hex: 0x7C2D12))
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(.white, in: Capsule())
            }
            .padding(.top, 2)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0xD97706), Color(hex: 0x9A3412)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: Color(hex: 0x9A3412).opacity(0.24), radius: 12, x: 0, y: 6)
    }
}

// MARK: - Interactive 2-Phase Nachtdienst-Pager Player

struct PagerChallengePlayerView: View {
    @ObservedObject var store: StudyStore
    let scenario: PagerScenario
    let useTimer: Bool
    @Environment(\.dismiss) private var dismiss

    @State private var selectedOrder: [String] = []
    @State private var priorityLocked = false
    private var selectedPhoneOrder: Int? { session.selectedPhoneOrder }
    @Environment(\.scenePhase) private var scenePhase
    @State private var session = PagerSessionState()
    private var remainingSeconds: Int { session.remainingSeconds }

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var priorityExact: Bool {
        selectedOrder == scenario.sortedCorrectCallIDs
    }

    private var topPriorityCorrect: Bool {
        selectedOrder.first == scenario.mostUrgentCall?.id
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Header Banner
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(scenario.shiftTime)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.orange)
                            Text(scenario.title)
                                .font(.headline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        Spacer()
                        if useTimer {
                            HStack(spacing: 5) {
                                Image(systemName: "timer")
                                Text("\(remainingSeconds)s")
                                    .monospacedDigit()
                            }
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(remainingSeconds <= 20 ? Theme.crimson : Theme.orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                (remainingSeconds <= 20 ? Theme.crimsonTint : Theme.orangeTint),
                                in: Capsule()
                            )
                        }
                    }
                    .clinicalCard(padding: 15)

                    // Phase 1: Prioritize 3 Incoming Calls
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Schritt 1 · Reihenfolge festlegen (1 → 2 → 3)", systemImage: "list.number")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            if !priorityLocked && !selectedOrder.isEmpty {
                                Button("Zurücksetzen") {
                                    Haptics.light()
                                    selectedOrder.removeAll()
                                }
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.textSecondary)
                            }
                        }

                        if !priorityLocked {
                            Text("Tippe die 3 eingehenden Anrufe in der Reihenfolge an, in der du sie abarbeitest (1 = sofort zuerst).")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    VStack(spacing: 12) {
                        ForEach(scenario.calls) { call in
                            pagerCallCard(call)
                        }
                    }

                    if !priorityLocked {
                        Button {
                            priorityLocked = true
                            if priorityExact {
                                Haptics.success()
                            } else if topPriorityCorrect {
                                Haptics.medium()
                            } else {
                                Haptics.error()
                            }
                        } label: {
                            Text("Priorisierung einloggen (\(selectedOrder.count)/3)")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.orange)
                        .disabled(selectedOrder.count != 3)
                    } else {
                        priorityFeedbackBanner
                            .id("priority-feedback")

                        phoneOrderSection
                            .id("phone-order")
                    }

                    if selectedPhoneOrder != nil {
                        debriefCard
                            .id("pager-debrief")
                    }
                }
                .padding(18)
            }
            .background(Theme.canvas)
            .onChange(of: priorityLocked) { locked in
                if locked {
                    withAnimation { proxy.scrollTo("priority-feedback", anchor: .top) }
                }
            }
            .onChange(of: selectedPhoneOrder) { val in
                if val != nil {
                    withAnimation { proxy.scrollTo("pager-debrief", anchor: .center) }
                }
            }
        }
        .navigationTitle("Nachtdienst-Pager")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Schließen") { dismiss() }
            }
        }
        .onAppear { if useTimer { session.start() } }
        .onChange(of: scenePhase) { phase in
            if phase == .active && useTimer && selectedPhoneOrder == nil { session.update() }
        }
        .onReceive(ticker) { _ in
            if useTimer && selectedPhoneOrder == nil { session.update() }
        }
    }

    private func pagerCallCard(_ call: PagerCall) -> some View {
        let userRank = selectedOrder.firstIndex(of: call.id).map { $0 + 1 }
        let isCorrectPosition = priorityLocked && userRank == call.priorityRank

        let borderColor: Color
        if priorityLocked {
            borderColor = call.priorityRank == 1 ? Theme.crimson : (call.priorityRank == 2 ? Theme.amber : Theme.emerald)
        } else if userRank != nil {
            borderColor = Theme.primary
        } else {
            borderColor = Theme.border
        }

        return Button {
            guard !priorityLocked else { return }
            Haptics.light()
            if let existing = selectedOrder.firstIndex(of: call.id) {
                selectedOrder.remove(at: existing)
            } else if selectedOrder.count < 3 {
                selectedOrder.append(call.id)
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    if let rank = userRank {
                        Text("\(rank).")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(priorityLocked ? (isCorrectPosition ? Theme.emerald : Theme.crimson) : Theme.primary, in: Circle())
                    } else {
                        Circle()
                            .strokeBorder(Theme.border, lineWidth: 1.5)
                            .frame(width: 26, height: 26)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text(call.station)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(call.caller)
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    Spacer()

                    if priorityLocked {
                        CategoryPill(
                            text: "Prio \(call.priorityRank) · \(call.urgencyLabel)",
                            color: call.priorityRank == 1 ? Theme.crimson : (call.priorityRank == 2 ? Theme.amber : Theme.emerald),
                            tint: call.priorityRank == 1 ? Theme.crimsonTint : (call.priorityRank == 2 ? Theme.amberTint : Theme.emeraldTint)
                        )
                    } else if let rank = userRank {
                        Text(rank == 1 ? "Zuerst" : (rank == 2 ? "Danach" : "Zuletzt"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.primary)
                    }
                }

                Text("„\(call.message)“")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                if priorityLocked {
                    Divider()
                    Text(call.reasoning)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: (userRank != nil || priorityLocked) ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(priorityLocked)
    }

    private var priorityFeedbackBanner: some View {
        let color = priorityExact ? Theme.emerald : (topPriorityCorrect ? Theme.amber : Theme.crimson)
        let tint = priorityExact ? Theme.emeraldTint : (topPriorityCorrect ? Theme.amberTint : Theme.crimsonTint)
        let title = priorityExact
            ? "Exakte Triage (1–2–3 getroffen)!"
            : (topPriorityCorrect ? "Wichtigsten Notfall (Prio 1) richtig erkannt!" : "Achtung: Prio 1 wurde verpasst!")

        return HStack(spacing: 10) {
            Image(systemName: priorityExact ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(color)
                if let urgent = scenario.mostUrgentCall {
                    Text("Sofort zuerst: \(urgent.station) (\(urgent.urgencyLabel))")
                        .font(.caption)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(tint)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(color.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private var phoneOrderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Schritt 2 · Sofort-Anordnung am Telefon", systemImage: "phone.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.cobalt)

            Text(scenario.phoneOrderPrompt)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 8) {
                ForEach(scenario.phoneOrderOptions.indices, id: \.self) { idx in
                    phoneOptionRow(idx)
                }
            }

            if let chosen = selectedPhoneOrder {
                let isRight = chosen == scenario.phoneOrderCorrectIndex
                VStack(alignment: .leading, spacing: 5) {
                    Label(isRight ? "Starke Telefon-Anordnung!" : "Bessere Erstmaßnahme", systemImage: isRight ? "checkmark.circle.fill" : "info.circle.fill")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(isRight ? Theme.emerald : Theme.amber)
                    Text(scenario.phoneOrderFeedback)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isRight ? Theme.emeraldTint : Theme.amberTint)
                )
            }
        }
        .clinicalCard()
    }

    private func phoneOptionRow(_ idx: Int) -> some View {
        let isAnswered = selectedPhoneOrder != nil
        let isCorrect = idx == scenario.phoneOrderCorrectIndex
        let isPicked = idx == selectedPhoneOrder

        let bg: Color
        let border: Color
        let icon: String
        let iconColor: Color

        if !isAnswered {
            bg = Theme.surfaceElevated
            border = Theme.border
            icon = "circle"
            iconColor = Theme.textMuted
        } else if isCorrect {
            bg = Theme.emeraldTint
            border = Theme.emerald
            icon = "checkmark.circle.fill"
            iconColor = Theme.emerald
        } else if isPicked {
            bg = Theme.crimsonTint
            border = Theme.crimson
            icon = "xmark.circle.fill"
            iconColor = Theme.crimson
        } else {
            bg = Theme.surfaceElevated.opacity(0.5)
            border = Theme.border.opacity(0.5)
            icon = "circle"
            iconColor = Theme.textMuted.opacity(0.45)
        }

        return Button {
            guard session.submit(idx) else { return }
            let right = idx == scenario.phoneOrderCorrectIndex
            if right {
                Haptics.success()
            } else {
                Haptics.error()
            }
            store.recordPagerResult(scenarioID: scenario.id, priorityExact: priorityExact, phoneOrderCorrect: right)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(iconColor)
                    .padding(.top, 1)
                Text(scenario.phoneOrderOptions[idx])
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(bg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(border, lineWidth: (isCorrect && isAnswered) || isPicked ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isAnswered)
    }

    private var debriefCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Oberarzt-Merksatz für den Dienst", systemImage: "lightbulb.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.amber)
            Text(scenario.oberarztPearl)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                Haptics.success()
                dismiss()
            } label: {
                Text("Nachtdienst-Einsatz abschließen")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.primary)
            .padding(.top, 4)
        }
        .clinicalCard()
    }
}
