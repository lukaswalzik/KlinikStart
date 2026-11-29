import SwiftUI

enum ClinicalCalculatorKind: String, CaseIterable, Identifiable {
    case cha2ds2va
    case wellsPE
    case wellsDVT
    case crb65
    case qsofaGCS
    case bgaHelper
    case correctedElectrolytes
    case qtc
    case weightDose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cha2ds2va: return "CHA₂DS₂-VA"
        case .wellsPE: return "Wells-Score LAE"
        case .wellsDVT: return "Wells-Score TVT"
        case .crb65: return "CRB-65 (Pneumonie)"
        case .qsofaGCS: return "qSOFA & GCS"
        case .bgaHelper: return "Anionenlücke & Winter"
        case .correctedElectrolytes: return "Korr. Ca²⁺ & Na⁺"
        case .qtc: return "QTc-Rechner"
        case .weightDose: return "Dosisrechner (mg/kg)"
        }
    }

    var subtitle: String {
        switch self {
        case .cha2ds2va: return "Antikoagulation bei Vorhofflimmern (ESC 2024)"
        case .wellsPE: return "Vortestwahrscheinlichkeit Lungenembolie"
        case .wellsDVT: return "Vortestwahrscheinlichkeit tiefe Venenthrombose"
        case .crb65: return "Schweregrad & Aufnahme bei Pneumonie"
        case .qsofaGCS: return "Sepsis-Screening & Bewusstseinsstatus"
        case .bgaHelper: return "Anionenlücke, Albumin-Korrektur & pCO₂-Kompensation"
        case .correctedElectrolytes: return "Kalzium bei Hypoalbuminämie · Natrium bei Glukose↑"
        case .qtc: return "Bazett & Fridericia inkl. Torsade-Warnung"
        case .weightDose: return "Einzel- & Tagesdosis nach Körpergewicht"
        }
    }

    var category: String {
        switch self {
        case .cha2ds2va, .wellsPE, .wellsDVT, .crb65, .qsofaGCS: return "Klinische Scores"
        case .bgaHelper, .correctedElectrolytes: return "Labor & BGA"
        case .qtc, .weightDose: return "EKG & Dosierung"
        }
    }

    var icon: String {
        switch self {
        case .cha2ds2va: return "heart.fill"
        case .wellsPE: return "lungs.fill"
        case .wellsDVT: return "figure.walk"
        case .crb65: return "wind"
        case .qsofaGCS: return "cross.case.fill"
        case .bgaHelper: return "testtube.2"
        case .correctedElectrolytes: return "drop.fill"
        case .qtc: return "waveform.path.ecg"
        case .weightDose: return "pills.fill"
        }
    }

    var accentName: String {
        switch self {
        case .cha2ds2va, .wellsPE, .qsofaGCS: return "red"
        case .wellsDVT, .crb65: return "orange"
        case .bgaHelper, .correctedElectrolytes: return "teal"
        case .qtc: return "blue"
        case .weightDose: return "purple"
        }
    }
}

struct CalculatorsListView: View {
    private let sections = ["Klinische Scores", "Labor & BGA", "EKG & Dosierung"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(sections, id: \.self) { sectionTitle in
                    let items = ClinicalCalculatorKind.allCases.filter { $0.category == sectionTitle }
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: sectionTitle)
                        VStack(spacing: 10) {
                            ForEach(items) { calc in
                                NavigationLink {
                                    CalculatorDetailView(kind: calc)
                                } label: {
                                    HStack(spacing: 13) {
                                        Image(systemName: calc.icon)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(Theme.accent(named: calc.accentName))
                                            .frame(width: 40, height: 40)
                                            .background(Theme.accentTint(named: calc.accentName), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(calc.title)
                                                .font(.subheadline.weight(.bold))
                                                .foregroundStyle(Theme.textPrimary)
                                            Text(calc.subtitle)
                                                .font(.caption)
                                                .foregroundStyle(Theme.textSecondary)
                                                .lineLimit(2)
                                        }
                                        Spacer(minLength: 4)
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(Theme.textMuted)
                                    }
                                    .clinicalCard(padding: 14, cornerRadius: 16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .background(Theme.canvas)
    }
}

struct CalculatorDetailView: View {
    let kind: ClinicalCalculatorKind

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                switch kind {
                case .cha2ds2va: CHA2DS2VAView()
                case .wellsPE: WellsPEView()
                case .wellsDVT: WellsDVTView()
                case .crb65: CRB65View()
                case .qsofaGCS: QSOFAGCSView()
                case .bgaHelper: BGAHelperView()
                case .correctedElectrolytes: CorrectedElectrolytesView()
                case .qtc: QTcCalculatorView()
                case .weightDose: WeightDoseCalculatorView()
                }

                Text("Hinweis: Rechenhilfe zur Auffrischung – klinische Entscheidungen immer im Kontext von Patient, Leitlinie und Labor-Referenzbereich prüfen.")
                    .font(.caption2)
                    .foregroundStyle(Theme.textMuted)
                    .padding(.horizontal, 4)
            }
            .padding(18)
        }
        .background(Theme.canvas)
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Shared UI Helpers for Calculators

private func severityColor(_ severity: ClinicalCalculators.Severity) -> Color {
    switch severity {
    case .low: return Theme.emerald
    case .moderate: return Theme.amber
    case .high: return Theme.orange
    case .critical: return Theme.crimson
    }
}

private func severityTint(_ severity: ClinicalCalculators.Severity) -> Color {
    switch severity {
    case .low: return Theme.emeraldTint
    case .moderate: return Theme.amberTint
    case .high: return Theme.orangeTint
    case .critical: return Theme.crimsonTint
    }
}

private func parseDecimal(_ raw: String) -> Double? {
    let cleaned = raw
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: ",", with: ".")
    return Double(cleaned)
}

private func formatDE(_ value: Double, decimals: Int = 1) -> String {
    String(format: "%.\(decimals)f", value).replacingOccurrences(of: ".", with: ",")
}

private struct ScoreResultBanner: View {
    let scoreText: String
    let headline: String
    let recommendation: String
    let severity: ClinicalCalculators.Severity

    var body: some View {
        let color = severityColor(severity)
        let tint = severityTint(severity)

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(scoreText)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(color)
                Spacer()
                Circle()
                    .fill(color)
                    .frame(width: 10, height: 10)
            }
            Text(headline)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text(recommendation)
                .font(.footnote)
                .foregroundStyle(Theme.textPrimary.opacity(0.9))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(tint)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(color.opacity(0.35), lineWidth: 1.2)
                )
        )
    }
}

private struct ScoreToggleRow: View {
    let title: String
    var detail: String? = nil
    let points: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            Haptics.light()
            isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isOn ? Theme.primary : Theme.textMuted)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                    if let detail {
                        Text(detail)
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 6)
                Text(points)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(isOn ? Theme.primary : Theme.textMuted)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isOn ? Theme.primaryTint : Theme.surfaceElevated, in: Capsule())
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct DecimalInputRow: View {
    let label: String
    let unit: String
    @Binding var text: String
    var placeholder: String = ""

    var body: some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            TextField(placeholder, text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .frame(width: 86)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
            Text(unit)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 48, alignment: .leading)
        }
    }
}

// MARK: - 1. CHA2DS2-VA View

private struct CHA2DS2VAView: View {
    @State private var c = false
    @State private var h = false
    @State private var a75 = false
    @State private var d = false
    @State private var s2 = false
    @State private var v = false
    @State private var a65 = false

    private var result: ClinicalCalculators.CHA2DS2VAResult {
        ClinicalCalculators.cha2ds2va(
            heartFailure: c,
            hypertension: h,
            age75Plus: a75,
            diabetes: d,
            strokeOrTIA: s2,
            vascularDisease: v,
            age65To74: a65
        )
    }

    var body: some View {
        VStack(spacing: 16) {
            ScoreResultBanner(
                scoreText: "\(result.score) / 8 Punkte",
                headline: result.headline,
                recommendation: result.recommendation,
                severity: result.severity
            )

            VStack(spacing: 4) {
                ScoreToggleRow(title: "C · Herzinsuffizienz / LV-Dysfunktion", points: "+1", isOn: $c)
                Divider()
                ScoreToggleRow(title: "H · Arterielle Hypertonie", points: "+1", isOn: $h)
                Divider()
                ScoreToggleRow(title: "A₂ · Alter ≥ 75 Jahre", points: "+2", isOn: $a75)
                    .onChange(of: a75) { newVal in if newVal { a65 = false } }
                Divider()
                ScoreToggleRow(title: "D · Diabetes mellitus", points: "+1", isOn: $d)
                Divider()
                ScoreToggleRow(title: "S₂ · Schlaganfall / TIA / Thromboembolie", points: "+2", isOn: $s2)
                Divider()
                ScoreToggleRow(title: "V · Gefäßerkrankung", detail: "Z. n. Myokardinfarkt, pAVK oder Aortenplaque", points: "+1", isOn: $v)
                Divider()
                ScoreToggleRow(title: "A · Alter 65–74 Jahre", points: "+1", isOn: $a65)
                    .onChange(of: a65) { newVal in if newVal { a75 = false } }
            }
            .clinicalCard(padding: 15)
        }
    }
}

// MARK: - 2. Wells PE View

private struct WellsPEView: View {
    @State private var dvtSigns = false
    @State private var peMostLikely = false
    @State private var hrOver100 = false
    @State private var immob = false
    @State private var prev = false
    @State private var hemoptysis = false
    @State private var cancer = false

    private var result: ClinicalCalculators.WellsPEResult {
        ClinicalCalculators.wellsPE(
            dvtSigns: dvtSigns,
            peMostLikely: peMostLikely,
            hrOver100: hrOver100,
            immobilizationOrSurgery: immob,
            previousDVTOrPE: prev,
            hemoptysis: hemoptysis,
            malignancy: cancer
        )
    }

    var body: some View {
        VStack(spacing: 16) {
            ScoreResultBanner(
                scoreText: "\(formatDE(result.score)) Punkte",
                headline: result.headline,
                recommendation: result.recommendation,
                severity: result.severity
            )

            VStack(spacing: 4) {
                ScoreToggleRow(title: "Klinische Zeichen einer TVT", detail: "Beinschwellung, Druckschmerz tiefe Venen", points: "+3,0", isOn: $dvtSigns)
                Divider()
                ScoreToggleRow(title: "LAE wahrscheinlicher als Alternativdiagnose", points: "+3,0", isOn: $peMostLikely)
                Divider()
                ScoreToggleRow(title: "Herzfrequenz > 100/min", points: "+1,5", isOn: $hrOver100)
                Divider()
                ScoreToggleRow(title: "Immobilisation ≥ 3 Tage oder OP ≤ 4 Wochen", points: "+1,5", isOn: $immob)
                Divider()
                ScoreToggleRow(title: "Frühere objektive TVT oder LAE", points: "+1,5", isOn: $prev)
                Divider()
                ScoreToggleRow(title: "Hämoptysen", points: "+1,0", isOn: $hemoptysis)
                Divider()
                ScoreToggleRow(title: "Aktive Malignomerkrankung (≤ 6 Monate)", points: "+1,0", isOn: $cancer)
            }
            .clinicalCard(padding: 15)
        }
    }
}

// MARK: - 3. Wells DVT View

private struct WellsDVTView: View {
    @State private var activeCancer = false
    @State private var paralysis = false
    @State private var bedridden = false
    @State private var tenderness = false
    @State private var entireLeg = false
    @State private var calf3cm = false
    @State private var pitting = false
    @State private var collaterals = false
    @State private var previousDVT = false
    @State private var alternativeLikely = false

    private var result: ClinicalCalculators.WellsDVTResult {
        ClinicalCalculators.wellsDVT(
            activeCancer: activeCancer,
            paralysisOrImmobilization: paralysis,
            bedriddenOrMajorSurgery: bedridden,
            localizedTenderness: tenderness,
            entireLegSwollen: entireLeg,
            calfSwellingOver3cm: calf3cm,
            pittingEdema: pitting,
            collateralVeins: collaterals,
            previousDVT: previousDVT,
            alternativeDiagnosisLikely: alternativeLikely
        )
    }

    var body: some View {
        VStack(spacing: 16) {
            ScoreResultBanner(
                scoreText: "\(result.score) Punkte",
                headline: result.headline,
                recommendation: result.recommendation,
                severity: result.severity
            )

            VStack(spacing: 4) {
                ScoreToggleRow(title: "Aktive Krebserkrankung", points: "+1", isOn: $activeCancer)
                Divider()
                ScoreToggleRow(title: "Lähmung / Parese / Gipsimmobilisation Bein", points: "+1", isOn: $paralysis)
                Divider()
                ScoreToggleRow(title: "Bettruhe > 3 Tage oder größere OP ≤ 12 Wo.", points: "+1", isOn: $bedridden)
                Divider()
                ScoreToggleRow(title: "Druckschmerz entlang der tiefen Beinvenen", points: "+1", isOn: $tenderness)
                Divider()
                ScoreToggleRow(title: "Schwellung des gesamten Beins", points: "+1", isOn: $entireLeg)
                Divider()
                ScoreToggleRow(title: "Unterschenkelumfang > 3 cm größer als Gegenseite", points: "+1", isOn: $calf3cm)
                Divider()
                ScoreToggleRow(title: "Eindrückbares Ödem (betroffenes Bein)", points: "+1", isOn: $pitting)
                Divider()
                ScoreToggleRow(title: "Nicht-variköse oberflächliche Kollateralvenen", points: "+1", isOn: $collaterals)
                Divider()
                ScoreToggleRow(title: "Frühere dokumentierte TVT", points: "+1", isOn: $previousDVT)
                Divider()
                ScoreToggleRow(title: "Alternative Diagnose mind. genauso wahrscheinlich", points: "−2", isOn: $alternativeLikely)
            }
            .clinicalCard(padding: 15)
        }
    }
}

// MARK: - 4. CRB-65 View

private struct CRB65View: View {
    @State private var confusion = false
    @State private var rr30 = false
    @State private var lowBP = false
    @State private var age65 = false

    private var result: ClinicalCalculators.CRB65Result {
        ClinicalCalculators.crb65(confusion: confusion, rr30Plus: rr30, lowBP: lowBP, age65Plus: age65)
    }

    var body: some View {
        VStack(spacing: 16) {
            ScoreResultBanner(
                scoreText: "\(result.score) / 4 Punkte",
                headline: result.headline,
                recommendation: result.recommendation,
                severity: result.severity
            )

            VStack(spacing: 4) {
                ScoreToggleRow(title: "C · Neu aufgetretene Verwirrtheit (Confusion)", points: "+1", isOn: $confusion)
                Divider()
                ScoreToggleRow(title: "R · Atemfrequenz ≥ 30/min", points: "+1", isOn: $rr30)
                Divider()
                ScoreToggleRow(title: "B · Blutdruck < 90 mmHg syst. oder ≤ 60 mmHg diast.", points: "+1", isOn: $lowBP)
                Divider()
                ScoreToggleRow(title: "65 · Alter ≥ 65 Jahre", points: "+1", isOn: $age65)
            }
            .clinicalCard(padding: 15)
        }
    }
}

// MARK: - 5. qSOFA & GCS View

private struct QSOFAGCSView: View {
    @State private var rr22 = false
    @State private var bp100 = false
    @State private var ams = false

    @State private var gcsEye = 4
    @State private var gcsVerbal = 5
    @State private var gcsMotor = 6

    private var qsofaResult: ClinicalCalculators.QSOFAResult {
        ClinicalCalculators.qsofa(rr22Plus: rr22, bpSys100OrLess: bp100, alteredMentalStatus: ams)
    }

    private var gcsSum: Int { gcsEye + gcsVerbal + gcsMotor }

    var body: some View {
        VStack(spacing: 16) {
            SectionHeaderLabel(title: "qSOFA · Sepsis-Schnellcheck", icon: "flame.fill")

            ScoreResultBanner(
                scoreText: "qSOFA \(qsofaResult.score) / 3",
                headline: qsofaResult.headline,
                recommendation: qsofaResult.recommendation,
                severity: qsofaResult.severity
            )

            VStack(spacing: 4) {
                ScoreToggleRow(title: "Atemfrequenz ≥ 22/min", points: "+1", isOn: $rr22)
                Divider()
                ScoreToggleRow(title: "Systolischer Blutdruck ≤ 100 mmHg", points: "+1", isOn: $bp100)
                Divider()
                ScoreToggleRow(title: "Bewusstseinsveränderung (GCS < 15)", points: "+1", isOn: $ams)
            }
            .clinicalCard(padding: 15)

            SectionHeaderLabel(title: "Glasgow Coma Scale (GCS)", icon: "brain.head.profile")

            ScoreResultBanner(
                scoreText: "GCS \(gcsSum) / 15",
                headline: gcsSum <= 8 ? "Schwere Bewusstseinsstörung (≤ 8)!" : (gcsSum <= 12 ? "Mittelschwere Beeinträchtigung" : "Wach bis leicht beeinträchtigt"),
                recommendation: gcsSum <= 8 ? "Atemwegsschutz gefährdet – Intubationsindikation („GCS ≤ 8, intubate“) und Ursache (BZ, BGA, cCT, Intoxikation) sofort klären!" : "Verlauf engmaschig dokumentieren (E\(gcsEye) V\(gcsVerbal) M\(gcsMotor)).",
                severity: gcsSum <= 8 ? .critical : (gcsSum <= 12 ? .high : .low)
            )

            VStack(spacing: 12) {
                Picker("Augenöffnen (E)", selection: $gcsEye) {
                    Text("4 · Spontan").tag(4)
                    Text("3 · Auf Ansprache").tag(3)
                    Text("2 · Auf Schmerzreiz").tag(2)
                    Text("1 · Kein Augenöffnen").tag(1)
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider()

                Picker("Verbale Antwort (V)", selection: $gcsVerbal) {
                    Text("5 · Orientiert").tag(5)
                    Text("4 · Verwirrt / desorientiert").tag(4)
                    Text("3 · Unzusammenhängende Worte").tag(3)
                    Text("2 · Unverständliche Laute").tag(2)
                    Text("1 · Keine verbale Reaktion").tag(1)
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider()

                Picker("Motorische Reaktion (M)", selection: $gcsMotor) {
                    Text("6 · Befolgt Aufforderungen").tag(6)
                    Text("5 · Gezielte Schmerzabwehr").tag(5)
                    Text("4 · Ungezielte Abwehr / Wegziehen").tag(4)
                    Text("3 · Beugesynergismen").tag(3)
                    Text("2 · Strecksynergismen").tag(2)
                    Text("1 · Keine motorische Reaktion").tag(1)
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .clinicalCard(padding: 15)
        }
    }
}

// MARK: - 6. BGA Anion Gap & Winter's Formula View

private struct BGAHelperView: View {
    @State private var naText = "136"
    @State private var clText = "100"
    @State private var hco3Text = "12"
    @State private var albText = "4,0"

    private var result: ClinicalCalculators.BGACalcResult? {
        guard let na = parseDecimal(naText),
              let cl = parseDecimal(clText),
              let hco3 = parseDecimal(hco3Text),
              let alb = parseDecimal(albText) else { return nil }
        return ClinicalCalculators.bgaAnionGapAndWinter(sodium: na, chloride: cl, bicarb: hco3, albuminGPerDL: alb)
    }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                DecimalInputRow(label: "Natrium (Na⁺)", unit: "mmol/l", text: $naText, placeholder: "136")
                Divider()
                DecimalInputRow(label: "Chlorid (Cl⁻)", unit: "mmol/l", text: $clText, placeholder: "100")
                Divider()
                DecimalInputRow(label: "Bikarbonat (HCO₃⁻)", unit: "mmol/l", text: $hco3Text, placeholder: "12")
                Divider()
                DecimalInputRow(label: "Albumin (Norm 4,0)", unit: "g/dl", text: $albText, placeholder: "4,0")
            }
            .clinicalCard(padding: 15)

            if let res = result {
                ScoreResultBanner(
                    scoreText: "AL \(formatDE(res.anionGap)) · korr. \(formatDE(res.correctedAnionGap)) mmol/l",
                    headline: "Winter-Formel (bei met. Azidose): pCO₂ \(formatDE(res.winterLow, decimals: 0))–\(formatDE(res.winterHigh, decimals: 0)) mmHg",
                    recommendation: "\(res.interpretation)\n\nLiegt der gemessene pCO₂ oberhalb des Winter-Bereichs, besteht zusätzlich eine respiratorische Azidose (z. B. Atemmuskelerschöpfung!).",
                    severity: res.severity
                )
            }
        }
    }
}

// MARK: - 7. Corrected Calcium & Corrected Sodium View

private struct CorrectedElectrolytesView: View {
    @State private var caText = "2,05"
    @State private var albText = "2,6"
    @State private var naText = "128"
    @State private var gluText = "480"

    private var corrCa: Double? {
        guard let ca = parseDecimal(caText), let alb = parseDecimal(albText) else { return nil }
        return ClinicalCalculators.correctedCalcium(measuredCalciumMmolL: ca, albuminGPerDL: alb)
    }

    private var corrNa: Double? {
        guard let na = parseDecimal(naText), na.isFinite, na > 0,
              let glu = parseDecimal(gluText), glu.isFinite, glu > 0 else { return nil }
        return ClinicalCalculators.correctedSodium(measuredSodiumMmolL: na, glucoseMgPerDL: glu)
    }

    var body: some View {
        VStack(spacing: 18) {
            SectionHeaderLabel(title: "Albumin-korrigiertes Kalzium", subtitle: "Ca_korr = Ca + 0,2 × (4,0 − Albumin in g/dl)", icon: "drop.fill")

            VStack(spacing: 12) {
                DecimalInputRow(label: "Gesamt-Kalzium", unit: "mmol/l", text: $caText, placeholder: "2,05")
                Divider()
                DecimalInputRow(label: "Serum-Albumin", unit: "g/dl", text: $albText, placeholder: "2,6")
            }
            .clinicalCard(padding: 15)

            if let val = corrCa {
                let sev: ClinicalCalculators.Severity = val >= 3.0 ? .critical : (val > 2.65 || val < 2.10 ? .high : .low)
                ScoreResultBanner(
                    scoreText: "Ca²⁺ korr.: \(formatDE(val, decimals: 2)) mmol/l",
                    headline: val >= 3.0 ? "Schwere Hyperkalzämie (≥ 3,0 mmol/l)!" : (val > 2.65 ? "Hyperkalzämie" : (val < 2.10 ? "Hypokalzämie" : "Normwertig (2,15–2,60 mmol/l)")),
                    recommendation: "Bei kritischen Patienten (Intensiv/Azidose) im Zweifel immer das direkt gemessene ionisierte Ca²⁺ in der BGA (Norm 1,15–1,32 mmol/l) heranziehen.",
                    severity: sev
                )
            }

            SectionHeaderLabel(title: "Glukose-korrigiertes Natrium (Katz)", subtitle: "Geschätztes Natrium bei Glukose 100 mg/dl", icon: "flame.fill")

            VStack(spacing: 12) {
                DecimalInputRow(label: "Gemessenes Natrium", unit: "mmol/l", text: $naText, placeholder: "128")
                Divider()
                DecimalInputRow(label: "Blutzucker", unit: "mg/dl", text: $gluText, placeholder: "480")
            }
            .clinicalCard(padding: 15)

            if let val = corrNa {
                let sev: ClinicalCalculators.Severity = val < 125 || val > 150 ? .critical : (val < 135 || val > 145 ? .moderate : .low)
                ScoreResultBanner(
                    scoreText: "Na⁺ korr.: \(formatDE(val)) mmol/l",
                    headline: val < 135 ? "Schätzwert erniedrigt" : (val > 145 ? "Schätzwert erhöht" : "Schätzwert im Referenzbereich"),
                    recommendation: "Katz-Schätzung: +1,6 mmol/l pro 100 mg/dl Glukose über 100 mg/dl. Bei ausgeprägter Hyperglykämie auch Osmolalität und Verlauf beurteilen.",
                    severity: sev
                )
            }
        }
    }
}

// MARK: - 8. QTc Calculator View

private struct QTcCalculatorView: View {
    @State private var qtText = "420"
    @State private var hrText = "82"

    private var result: ClinicalCalculators.QTcResult? {
        guard let qt = parseDecimal(qtText), let hr = parseDecimal(hrText), qt > 100, hr >= 20 else { return nil }
        return ClinicalCalculators.qtc(qtMs: qt, heartRateBPM: hr)
    }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                DecimalInputRow(label: "Gemessene QT-Zeit", unit: "ms", text: $qtText, placeholder: "420")
                Divider()
                DecimalInputRow(label: "Herzfrequenz", unit: "/min", text: $hrText, placeholder: "82")
            }
            .clinicalCard(padding: 15)

            if let res = result {
                ScoreResultBanner(
                    scoreText: "Bazett \(formatDE(res.bazettMs, decimals: 0)) ms · Fridericia \(formatDE(res.fridericiaMs, decimals: 0)) ms",
                    headline: res.headline,
                    recommendation: res.recommendation,
                    severity: res.severity
                )
            }
        }
    }
}

// MARK: - 9. Weight-Based Dose Calculator View

private struct WeightDoseCalculatorView: View {
    @State private var weightText = "75"
    @State private var dosePerKgText = "1,0"
    @State private var dosesPerDay = 2

    private var result: ClinicalCalculators.WeightDoseResult? {
        guard let w = parseDecimal(weightText), let d = parseDecimal(dosePerKgText), w > 0, d > 0 else { return nil }
        return ClinicalCalculators.weightBasedDose(weightKg: w, mgPerKg: d, dosesPerDay: dosesPerDay)
    }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                DecimalInputRow(label: "Körpergewicht", unit: "kg", text: $weightText, placeholder: "75")
                Divider()
                DecimalInputRow(label: "Einzeldosis", unit: "mg/kg", text: $dosePerKgText, placeholder: "1,0")
                Divider()
                Stepper(value: $dosesPerDay, in: 1...6) {
                    HStack {
                        Text("Gaben pro Tag")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text("\(dosesPerDay)× täglich")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.primary)
                    }
                }
            }
            .clinicalCard(padding: 15)

            if let res = result {
                ScoreResultBanner(
                    scoreText: "Einzeldosis: \(formatDE(res.singleDoseMg)) mg",
                    headline: "Tagesgesamtdosis (\(dosesPerDay)×/d): \(formatDE(res.dailyDoseMg)) mg",
                    recommendation: "Beispiele im Dienst: Enoxaparin therapeutisch 1 mg/kg 2×/d s.c. (eGFR ≥ 30) · Paracetamol Kind 10–15 mg/kg ED (max. 60 mg/kg/d) · Ibuprofen Kind 10 mg/kg ED (max. 30 mg/kg/d). Immer Maximaldosis & Nierenfunktion gegenprüfen!",
                    severity: .low
                )
            }
        }
    }
}
