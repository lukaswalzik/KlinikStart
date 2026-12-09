import SwiftUI

struct CasesView: View {
    @ObservedObject var store: StudyStore
    let bundle: CurriculumBundle

    @State private var selectedSegment: CaseSegment = .pager
    @State private var selectedCategory: String = "Alle"

    enum CaseSegment: String, CaseIterable {
        case pager = "Pager"
        case drills = "Drills"
        case offline = "Fälle"
        case mistral = "KI"
    }

    private var categories: [String] {
        let unique = Array(Set(bundle.cases.map(\.category))).sorted()
        return ["Alle"] + unique
    }

    private var filteredCases: [ClinicalCase] {
        guard selectedCategory != "Alle" else { return bundle.cases }
        return bundle.cases.filter { $0.category == selectedCategory }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Modus", selection: $selectedSegment) {
                ForEach(CaseSegment.allCases, id: \.self) { seg in
                    Text(seg.rawValue).tag(seg)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Theme.canvas)

            switch selectedSegment {
            case .pager:
                PagerHubView(store: store, bundle: bundle)
            case .drills:
                DrillTrainerHubView(store: store, bundle: bundle)
            case .offline:
                offlineCasesList
            case .mistral:
                MistralCaseSimulatorView(bundle: bundle)
            }
        }
        .background(Theme.canvas)
        .navigationTitle("Klinik")
    }

    private var offlineCasesList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Horizontal Category Filter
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
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(active ? Theme.primary : Theme.surface)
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

                VStack(spacing: 12) {
                    ForEach(filteredCases) { item in
                        NavigationLink {
                            ClinicalCasePlayerView(store: store, clinicalCase: item)
                        } label: {
                            caseCard(item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .padding(.top, 6)
        }
    }

    private func caseCard(_ item: ClinicalCase) -> some View {
        let isDone = store.progress.completedCaseIDs.contains(item.id)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                CategoryPill(text: item.category, color: Theme.crimson, tint: Theme.crimsonTint, icon: "cross.case.fill")
                CategoryPill(text: item.difficulty, color: Theme.textSecondary, tint: Theme.surfaceElevated)
                Spacer()
                if isDone {
                    Label("Gelöst", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.emerald)
                } else {
                    Label("\(item.minutes) Min.", systemImage: "clock")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.textMuted)
                }
            }

            Text(item.title)
                .font(.headline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.leading)

            Text(item.setting)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.primary)

            Text(item.presentation)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            HStack(spacing: 12) {
                Label("HF \(item.vitals.hr)", systemImage: "heart.fill")
                    .foregroundStyle(Theme.crimson)
                Label("RR \(item.vitals.bpSys)/\(item.vitals.bpDia)", systemImage: "gauge")
                    .foregroundStyle(Theme.textSecondary)
                Label("SpO₂ \(item.vitals.spo2)%", systemImage: "lungs.fill")
                    .foregroundStyle(Theme.cobalt)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.textMuted)
            }
            .font(.caption2.weight(.semibold).monospacedDigit())
            .padding(.top, 2)
        }
        .clinicalCard(padding: 16)
    }
}

// MARK: - Interactive Multi-Step Clinical Case Player

struct ClinicalCasePlayerView: View {
    @ObservedObject var store: StudyStore
    let clinicalCase: ClinicalCase

    @State private var unlockedStepIndex = 0
    @State private var answers: [String: Int] = [:]
    @State private var showDebrief = false

    private var score: Int {
        clinicalCase.steps.filter { answers[$0.id] == $0.correctIndex }.count
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Header & Presentation
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            CategoryPill(text: clinicalCase.setting, color: Theme.crimson, tint: Theme.crimsonTint, icon: "clock.fill")
                            Spacer()
                            CategoryPill(text: clinicalCase.category, color: Theme.primary, tint: Theme.primaryTint)
                        }
                        Text(clinicalCase.title)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(clinicalCase.presentation)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .clinicalCard()

                    // Live Bedside Vitals Monitor
                    VitalsMonitorView(vitals: clinicalCase.vitals)

                    // Progressive Steps
                    ForEach(Array(clinicalCase.steps.enumerated()), id: \.element.id) { index, step in
                        if index <= unlockedStepIndex {
                            stepCard(step: step, index: index)
                                .id("step-\(index)")
                        }
                    }

                    // Oberarzt Debrief
                    if showDebrief {
                        debriefCard
                            .id("debrief")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(Theme.canvas)
            .onChange(of: unlockedStepIndex) { newIdx in
                withAnimation {
                    proxy.scrollTo("step-\(newIdx)", anchor: .top)
                }
            }
            .onChange(of: showDebrief) { shown in
                if shown {
                    withAnimation {
                        proxy.scrollTo("debrief", anchor: .top)
                    }
                }
            }
        }
        .navigationTitle("Dienstfall")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func stepCard(step: CaseStep, index: Int) -> some View {
        let chosen = answers[step.id]
        let isLast = index == clinicalCase.steps.count - 1

        return VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("SCHRITT \(index + 1) VON \(clinicalCase.steps.count)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.primary)
                Spacer()
                if chosen != nil {
                    Image(systemName: chosen == step.correctIndex ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .foregroundStyle(chosen == step.correctIndex ? Theme.emerald : Theme.amber)
                }
            }

            Text(step.title)
                .font(.headline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)

            Text(step.narrative)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary.opacity(0.92))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            if let presetKey = step.ecgPreset, let preset = ECGPreset(rawValue: presetKey) {
                ECGStripView(preset: preset, title: "Aktuelles 12-Kanal-EKG", showLabelBadge: chosen != nil, enableCaliper: true)
            }

            if let items = step.labItems, !items.isEmpty {
                LabPanelView(title: "Aktueller Befund", items: items)
            }

            Divider()

            Text(step.question)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)

            VStack(spacing: 8) {
                ForEach(step.options.indices, id: \.self) { optIdx in
                    caseOptionButton(step: step, optIdx: optIdx, chosen: chosen)
                }
            }

            if let chosen {
                let isCorrect = chosen == step.correctIndex
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: isCorrect ? "checkmark.circle.fill" : "info.circle.fill")
                            .foregroundStyle(isCorrect ? Theme.emerald : Theme.amber)
                        Text(isCorrect ? "Souverän entschieden" : "Oberarzt-Hinweis")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(isCorrect ? Theme.emerald : Theme.amber)
                    }
                    Text(step.feedback)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isCorrect ? Theme.emeraldTint : Theme.amberTint)
                )

                if index == unlockedStepIndex {
                    Button {
                        Haptics.medium()
                        if isLast {
                            showDebrief = true
                            store.markCaseCompleted(clinicalCase.id)
                            Haptics.success()
                        } else {
                            unlockedStepIndex += 1
                        }
                    } label: {
                        Text(isLast ? "Oberarzt-Debriefing anzeigen" : "Weiter zu Schritt \(index + 2)")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.primary)
                }
            }
        }
        .clinicalCard()
    }

    private func caseOptionButton(step: CaseStep, optIdx: Int, chosen: Int?) -> some View {
        let isAnswered = chosen != nil
        let isCorrect = optIdx == step.correctIndex
        let isPicked = optIdx == chosen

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
            iconColor = Theme.textMuted.opacity(0.5)
        }

        return Button {
            answers[step.id] = optIdx
            if optIdx == step.correctIndex {
                Haptics.success()
            } else {
                Haptics.error()
            }
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(iconColor)
                    .padding(.top, 1)
                Text(step.options[optIdx])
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
                            .strokeBorder(border, lineWidth: isCorrect && isAnswered || isPicked ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isAnswered)
    }

    private var debriefCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.emerald)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Oberarzt-Debriefing")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(score) von \(clinicalCase.steps.count) Entscheidungen direkt getroffen")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Text(clinicalCase.debrief.summary)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
                .lineSpacing(3)

            VStack(alignment: .leading, spacing: 7) {
                Text("Kernmaßnahmen im echten Dienst")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.primary)
                ForEach(clinicalCase.debrief.keyActions, id: \.self) { action in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.primary)
                            .padding(.top, 3)
                        Text(action)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Label("Typische Falle", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.crimson)
                Text(clinicalCase.debrief.pitfall)
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.crimsonTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .clinicalCard()
    }
}

// MARK: - Mistral AI Live Clinical Case Simulator

struct MistralCaseSimulatorView: View {
    let bundle: CurriculumBundle

    @StateObject private var simulator = MistralCaseSimulator()
    @State private var draftMessage = ""
    @State private var focusTopic = ""
    @State private var showKeySheet = false

    private let quickActions = [
        "Vitalwerte & körperliche Untersuchung",
        "12-Kanal-EKG anfordern",
        "BGA & Basislabor anfordern",
        "Oberarzt-Feedback & Auflösung"
    ]

    var body: some View {
        VStack(spacing: 0) {
            if !simulator.hasAPIKey {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "sparkles")
                                    .font(.title2)
                                    .foregroundStyle(Theme.violet)
                                    .frame(width: 44, height: 44)
                                    .background(Theme.violetTint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Mistral KI-Falltrainer")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Optional · Mit eigenem API-Key")
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }

                            Text("Trainiere unbegrenzt realistische Notaufnahme- und Nachtdienst-Fälle im freien Dialog: Fordere gezielt EKG, BGA und Labor an, triff Anordnungen und erhalte am Ende strukturiertes Oberarzt-Feedback.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .lineSpacing(3)

                            VStack(alignment: .leading, spacing: 8) {
                                Label("Key wird sicher in deiner iOS-Keychain gespeichert", systemImage: "lock.shield.fill")
                                Label("Direkte Verbindung zu api.mistral.ai (kein Drittserver)", systemImage: "network")
                                Label("Alle \(bundle.allLessonSummaries.count) Lektionen, Karteikarten und \(bundle.cases.count) Dienstfälle sind offline verfügbar", systemImage: "wifi.slash")
                            }
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)

                            Button {
                                showKeySheet = true
                            } label: {
                                Text("Mistral API-Key jetzt einrichten")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.violet)
                        }
                        .clinicalCard()
                    }
                    .padding(18)
                }
            } else if !simulator.activeCaseStarted {
                setupLauncherView
            } else {
                activeChatView
            }
        }
        .sheet(isPresented: $showKeySheet) {
            NavigationStack {
                MistralQuickSetupSheet()
            }
        }
    }

    private var setupLauncherView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        CategoryPill(text: "MISTRAL AKTIV", color: Theme.emerald, tint: Theme.emeraldTint, icon: "checkmark.circle.fill")
                        Spacer()
                        Text(simulator.currentModel.rawValue)
                            .font(.caption2.monospaced())
                            .foregroundStyle(Theme.textMuted)
                    }

                    Text("Neuen KI-Dienstfall starten")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Wähle dein klinisches Setting. Du übernimmst die Rolle als diensthabende/r Assistenzarzt/ärztin.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(ClinicalSettingPreset.allCases) { setting in
                            let selected = simulator.selectedSetting == setting
                            Button {
                                Haptics.light()
                                simulator.selectedSetting = setting
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Image(systemName: setting.icon)
                                        .font(.headline)
                                        .foregroundStyle(selected ? .white : Theme.violet)
                                    Text(setting.rawValue)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(selected ? .white : Theme.textPrimary)
                                        .multilineTextAlignment(.leading)
                                }
                                .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(selected ? Theme.violet : Theme.surfaceElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(selected ? Color.clear : Theme.border, lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    TextField("Optionaler Schwerpunkt (z.B. Hyperkaliämie, Dyspnoe)", text: $focusTopic)
                        .textFieldStyle(.roundedBorder)
                        .font(.subheadline)

                    Button {
                        Haptics.medium()
                        Task {
                            await simulator.startNewCase(setting: simulator.selectedSetting, focusTopic: focusTopic)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Simulation starten")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.violet)
                }
                .clinicalCard()
            }
            .padding(18)
        }
    }

    private var activeChatView: some View {
        VStack(spacing: 0) {
            HStack {
                CategoryPill(text: simulator.selectedSetting.rawValue, color: Theme.violet, tint: Theme.violetTint, icon: simulator.selectedSetting.icon)
                Spacer()
                Button("Neuer Fall") {
                    simulator.reset()
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.primary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(Theme.surface)

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(simulator.visibleMessages) { msg in
                            HStack {
                                if msg.role == .user { Spacer(minLength: 42) }
                                Text(msg.text)
                                    .font(.subheadline)
                                    .foregroundStyle(msg.role == .user ? .white : Theme.textPrimary)
                                    .padding(13)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(msg.role == .user ? Theme.primary : Theme.surface)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .strokeBorder(msg.role == .user ? Color.clear : Theme.border, lineWidth: 1)
                                            )
                                    )
                                if msg.role != .user { Spacer(minLength: 28) }
                            }
                            .id(msg.id)
                        }

                        if simulator.isLoading {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("Befunde werden vorbereitet...")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                            }
                            .padding(.vertical, 6)
                        }

                        if let err = simulator.errorMessage {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(Theme.crimson)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.crimsonTint, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(16)
                }
                .onChange(of: simulator.visibleMessages.count) { _ in
                    if let last = simulator.visibleMessages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            // Quick Clinical Prompt Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickActions, id: \.self) { prompt in
                        Button {
                            Task { await simulator.sendUserMessage(prompt) }
                        } label: {
                            Text(prompt)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Theme.primary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Theme.primaryTint, in: Capsule())
                        }
                        .disabled(simulator.isLoading)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .background(Theme.surface)

            Divider()

            HStack(spacing: 10) {
                TextField("Anordnung, Frage oder Verdachtsdiagnose...", text: $draftMessage, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .font(.subheadline)

                Button {
                    let text = draftMessage
                    draftMessage = ""
                    Task { await simulator.sendUserMessage(text) }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || simulator.isLoading ? Theme.textMuted : Theme.primary)
                }
                .disabled(draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || simulator.isLoading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Theme.surface)
        }
    }
}

private struct MistralQuickSetupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey = KeychainStore.loadAPIKey()
    @AppStorage("mistral-model") private var selectedModel = MistralModel.small.rawValue

    var body: some View {
        Form {
            Section {
                SecureField("Mistral API-Key einfügen", text: $apiKey)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Picker("Modell", selection: $selectedModel) {
                    ForEach(MistralModel.allCases) { model in
                        Text(model.label).tag(model.rawValue)
                    }
                }
            } header: {
                Text("Mistral API Konfiguration")
            } footer: {
                Text("Der Key wird ausschließlich in deiner lokalen iOS-Keychain gespeichert und direkt für Anfragen an api.mistral.ai genutzt.")
            }

            Section {
                Button("Speichern") {
                    KeychainStore.saveAPIKey(apiKey)
                    Haptics.success()
                    dismiss()
                }
                .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle("Mistral einrichten")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Abbrechen") { dismiss() }
            }
        }
    }
}
