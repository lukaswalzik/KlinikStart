import SwiftUI

struct DrillSessionConfig: Identifiable {
    let id = UUID()
    let title: String
    let drills: [DiagnosticDrill]
}

// MARK: - Befund-Trainer Hub (Embedded in Klinik Tab & Reachable from Heute)

struct DrillTrainerHubView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @State private var onlyUnsolved = false
    @State private var activeSession: DrillSessionConfig? = nil
    @State private var showECGAtlas = false

    private var totalDrills: Int { bundle.drills.count }
    private var solvedTotal: Int {
        bundle.drills.filter { store.progress.solvedDrillIDs.contains($0.id) }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                statsStrip

                Toggle(isOn: $onlyUnsolved) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Nur ungelöste Befunde trainieren")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Fokussiert gezielt auf Muster, die du noch nicht sicher getroffen hast.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .tint(Theme.primary)
                .clinicalCard(padding: 15, cornerRadius: 18)

                SectionHeaderLabel(
                    title: "Gezielt nach Befundart",
                    subtitle: "Alle Befunde erscheinen blind – ohne Diagnose-Spoiler",
                    icon: "scope"
                )

                VStack(spacing: 12) {
                    modalityCard(
                        modality: .ecg,
                        title: "EKG-Schnelltrainer",
                        subtitle: "16 Muster inkl. Vorhofflattern, RSB, Perikarditis, Torsade, WPW & Schrittmacher + digitales EKG-Lineal",
                        color: Theme.crimson,
                        tint: Theme.crimsonTint
                    )

                    modalityCard(
                        modality: .bga,
                        title: "BGA-Schnelltrainer",
                        subtitle: "Säure-Basen, Anionenlücke, Laktat, COPD-Hyperkapnie, DKA & CO-Intoxikation sicher deuten",
                        color: Theme.cobalt,
                        tint: Theme.cobaltTint
                    )

                    modalityCard(
                        modality: .lab,
                        title: "Labor-Schnelltrainer",
                        subtitle: "Blutbild, Hämolyse/TMA, HIT II, Pseudothrombozytopenie, Leber, Niere, SIADH & HELLP",
                        color: Theme.primary,
                        tint: Theme.primaryTint
                    )
                }

                // ECG Visual Atlas Entry
                Button {
                    Haptics.light()
                    showECGAtlas = true
                } label: {
                    HStack(spacing: 13) {
                        Image(systemName: "waveform.path.ecg.rectangle.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Theme.orange)
                            .frame(width: 44, height: 44)
                            .background(Theme.orangeTint, in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                        VStack(alignment: .leading, spacing: 3) {
                            Text("EKG-Atlas (Alle 16 Muster)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("Alle Kurven direkt vergleichen & mit dem digitalen Lineal ausmessen")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.textMuted)
                    }
                    .clinicalCard(padding: 15)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Theme.canvas)
        .sheet(item: $activeSession) { config in
            NavigationStack {
                DrillSessionView(store: store, config: config)
            }
        }
        .sheet(isPresented: $showECGAtlas) {
            NavigationStack {
                ECGAtlasView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Fertig") { showECGAtlas = false }
                        }
                    }
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                CategoryPill(text: "BLIND-BEFUNDUNG · 3 MIN.", color: .white, tint: Color.white.opacity(0.18), icon: "eye.slash.fill")
                Spacer()
                Text("\(solvedTotal)/\(totalDrills) sicher")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.86))
            }

            Text("EKG, BGA & Labor\nauf einen Blick")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)

            Text("Trainiere schnelle klinische Mustererkennung wie im echten Dienst: erst den blinden Befund lesen, dann entscheiden – und sofort die 5-Sekunden-Erkennungsmerkmale prüfen.")
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.86))

            Button {
                launchSession(title: "Dienst-Mix (EKG · BGA · Labor)", modality: nil, limit: 8)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                    Text("8 gemischte Befunde starten")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color(hex: 0x7F1D1D))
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
                colors: [Color(hex: 0xB91C1C), Color(hex: 0x7F1D1D)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: Color(hex: 0x7F1D1D).opacity(0.22), radius: 12, x: 0, y: 6)
    }

    private var statsStrip: some View {
        HStack(spacing: 10) {
            DrillMiniStat(title: "Befunde sicher", value: "\(solvedTotal)/\(totalDrills)", color: Theme.emerald)
            DrillMiniStat(title: "Absolviert", value: "\(store.progress.drillAttempts)", color: Theme.primary)
            DrillMiniStat(
                title: "Trefferquote",
                value: store.progress.drillAccuracyPercent.map { "\($0)%" } ?? "–",
                color: Theme.cobalt
            )
        }
    }

    private func modalityCard(modality: DiagnosticDrill.Modality, title: String, subtitle: String, color: Color, tint: Color) -> some View {
        let pool = bundle.drills(for: modality)
        let solved = pool.filter { store.progress.solvedDrillIDs.contains($0.id) }.count

        return Button {
            launchSession(title: title, modality: modality, limit: pool.count)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: modality.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(color)
                    .frame(width: 46, height: 46)
                    .background(tint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text("\(solved)/\(pool.count)")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(solved == pool.count ? Theme.emerald : color)
                    }
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }

                Image(systemName: "play.circle.fill")
                    .font(.title3)
                    .foregroundStyle(color)
            }
            .clinicalCard(padding: 15, cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    private func launchSession(title: String, modality: DiagnosticDrill.Modality?, limit: Int) {
        let base = bundle.drills(for: modality)
        let filtered: [DiagnosticDrill]
        if onlyUnsolved {
            let unsolved = base.filter { !store.progress.solvedDrillIDs.contains($0.id) }
            filtered = unsolved.isEmpty ? base : unsolved
        } else {
            filtered = base
        }
        let picked = Array(filtered.shuffled().prefix(limit))
        guard !picked.isEmpty else { return }
        Haptics.medium()
        activeSession = DrillSessionConfig(title: title, drills: picked)
    }
}

private struct DrillMiniStat: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(Theme.border.opacity(0.8), lineWidth: 1)
                )
        )
    }
}

// MARK: - Active Blind Diagnostic Drill Session

struct DrillSessionView: View {
    @ObservedObject var store: StudyStore
    let config: DrillSessionConfig
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var selectedOption: Int? = nil
    @State private var sessionCorrect = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if index < config.drills.count {
                        let drill = config.drills[index]
                        let isAnswered = selectedOption != nil

                        // Top Progress
                        VStack(spacing: 8) {
                            HStack {
                                CategoryPill(
                                    text: drill.modality.title,
                                    color: modalityColor(drill.modality),
                                    tint: modalityTint(drill.modality),
                                    icon: drill.modality.icon
                                )
                                CategoryPill(
                                    text: drill.difficulty,
                                    color: Theme.textSecondary,
                                    tint: Theme.surface
                                )
                                Spacer()
                                Text("Befund \(index + 1) / \(config.drills.count)")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            ProgressView(value: Double(index + 1), total: Double(config.drills.count))
                                .tint(modalityColor(drill.modality))
                        }
                        .id("drill-top")

                        // Short Clinical Vignette (Zero Diagnosis Spoiler!)
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Klinischer Kontext", systemImage: "person.text.rectangle")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.primary)
                            Text(drill.clinicalContext)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .clinicalCard(padding: 15)

                        // Blind Visual Finding (ECG with Caliper OR BGA/Lab Panel)
                        if drill.modality == .ecg,
                           let key = drill.ecgPreset,
                           let preset = ECGPreset(rawValue: key) {
                            ECGStripView(
                                preset: preset,
                                title: drill.ecgLeadHint ?? "12-Kanal-EKG · 25 mm/s",
                                showLabelBadge: isAnswered,
                                enableCaliper: true
                            )
                            .id("ecg-\(drill.id)")
                        } else if let items = drill.labItems, !items.isEmpty {
                            LabPanelView(
                                title: drill.modality == .bga ? "BGA-Ausdruck (blind)" : "KIS-Laborbefund (blind)",
                                items: items
                            )
                        }

                        // Question & 4 Options
                        VStack(alignment: .leading, spacing: 12) {
                            Text(drill.question)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)

                            VStack(spacing: 8) {
                                ForEach(drill.options.indices, id: \.self) { optIdx in
                                    optionButton(drill: drill, optIdx: optIdx)
                                }
                            }
                        }
                        .clinicalCard(padding: 16)

                        // Post-Answer Clinical Resolution
                        if let chosen = selectedOption {
                            let isRight = chosen == drill.correctIndex
                            resolutionCard(drill: drill, isRight: isRight)
                                .id("drill-resolution")

                            Button {
                                Haptics.light()
                                withAnimation {
                                    selectedOption = nil
                                    index += 1
                                }
                            } label: {
                                Text(index + 1 == config.drills.count ? "Runde auswerten" : "Nächster Befund")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.primary)
                        }
                    } else {
                        completionSummary
                    }
                }
                .padding(18)
            }
            .background(Theme.canvas)
            .onChange(of: index) { _ in
                withAnimation { proxy.scrollTo("drill-top", anchor: .top) }
            }
            .onChange(of: selectedOption) { newVal in
                if newVal != nil {
                    withAnimation { proxy.scrollTo("drill-resolution", anchor: .center) }
                }
            }
        }
        .navigationTitle(config.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Beenden") { dismiss() }
            }
        }
    }

    private func optionButton(drill: DiagnosticDrill, optIdx: Int) -> some View {
        let isAnswered = selectedOption != nil
        let isCorrect = optIdx == drill.correctIndex
        let isPicked = optIdx == selectedOption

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
            selectedOption = optIdx
            let right = optIdx == drill.correctIndex
            if right {
                sessionCorrect += 1
                Haptics.success()
            } else {
                Haptics.error()
            }
            store.recordDrillResult(drillID: drill.id, isCorrect: right)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(iconColor)
                    .padding(.top, 1)
                Text(drill.options[optIdx])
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

    private func resolutionCard(drill: DiagnosticDrill, isRight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: isRight ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.title3)
                    .foregroundStyle(isRight ? Theme.emerald : Theme.amber)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isRight ? "Treffer! Befund sicher erkannt" : "Auflösung")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isRight ? Theme.emerald : Theme.amber)
                    Text(drill.diagnosisTitle)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Woran erkennst du es in 5 Sekunden?")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.primary)
                ForEach(drill.keyFindings, id: \.self) { clue in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(Theme.primary)
                            .frame(width: 6, height: 6)
                            .padding(.top, 6)
                        Text(clue)
                            .font(.footnote)
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Label("Sofortmaßnahme im Dienst", systemImage: "stethoscope")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.cobalt)
                Text(drill.immediateAction)
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.cobaltTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .clinicalCard()
    }

    private var completionSummary: some View {
        let ratio = Double(sessionCorrect) / Double(max(1, config.drills.count))
        return VStack(spacing: 16) {
            Image(systemName: ratio >= 0.75 ? "trophy.fill" : "waveform.path.ecg")
                .font(.system(size: 48))
                .foregroundStyle(ratio >= 0.75 ? Theme.amber : Theme.primary)
            Text("\(sessionCorrect) von \(config.drills.count) Befunden erkannt")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text(ratio >= 0.85
                 ? "Starkes klinisches Auge! Diese Muster erkennst du im Nachtdienst in Sekunden."
                 : "Super Training – nutze „Nur ungelöste Befunde“, um knifflige Muster direkt zu festigen.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                Haptics.success()
                dismiss()
            } label: {
                Text("Fertig")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.primary)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .clinicalCard(padding: 26)
        .onAppear { Haptics.success() }
    }

    private func modalityColor(_ m: DiagnosticDrill.Modality) -> Color {
        switch m {
        case .ecg: return Theme.crimson
        case .bga: return Theme.cobalt
        case .lab: return Theme.primary
        }
    }

    private func modalityTint(_ m: DiagnosticDrill.Modality) -> Color {
        switch m {
        case .ecg: return Theme.crimsonTint
        case .bga: return Theme.cobaltTint
        case .lab: return Theme.primaryTint
        }
    }
}

// MARK: - 16-Pattern Interactive Visual ECG Atlas

struct ECGAtlasView: View {
    @State private var selectedCategory = "Alle"

    private var categories: [String] {
        let ordered = ["Alle", "Basisrhythmus", "Supraventrikulär", "ST-Strecke", "QRS & Leitung", "AV-Block & SM", "Hochrisiko-Notfall"]
        return ordered
    }

    private var filteredPresets: [ECGPreset] {
        guard selectedCategory != "Alle" else { return ECGPreset.allCases }
        return ECGPreset.allCases.filter { $0.shortCategory == selectedCategory }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { cat in
                            let active = selectedCategory == cat
                            Button {
                                Haptics.light()
                                selectedCategory = cat
                            } label: {
                                Text(cat)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(active ? .white : Theme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(active ? Theme.crimson : Theme.surface)
                                            .overlay(
                                                Capsule().strokeBorder(active ? Color.clear : Theme.border, lineWidth: 1)
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                }

                VStack(spacing: 14) {
                    ForEach(filteredPresets) { preset in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                CategoryPill(text: preset.shortCategory, color: Theme.crimson, tint: Theme.crimsonTint)
                                Spacer()
                            }
                            ECGStripView(
                                preset: preset,
                                title: preset.label,
                                caption: preset.atlasKeyClue,
                                showLabelBadge: false,
                                enableCaliper: true
                            )
                        }
                        .clinicalCard(padding: 14)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .padding(.top, 8)
        }
        .background(Theme.canvas)
        .navigationTitle("EKG-Atlas (16 Muster)")
        .navigationBarTitleDisplayMode(.inline)
    }
}
