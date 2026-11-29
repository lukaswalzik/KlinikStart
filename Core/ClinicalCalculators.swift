import Foundation

// MARK: - Pure Clinical Formulas & Medical Scores (100% Offline & Unit-Tested)

enum ClinicalCalculators {

    // MARK: 1. CHA2DS2-VA (ESC 2024)

    struct CHA2DS2VAResult {
        let score: Int
        let headline: String
        let recommendation: String
        let severity: Severity
    }

    enum Severity: String {
        case low
        case moderate
        case high
        case critical
    }

    static func cha2ds2va(
        heartFailure: Bool,
        hypertension: Bool,
        age75Plus: Bool,
        diabetes: Bool,
        strokeOrTIA: Bool,
        vascularDisease: Bool,
        age65To74: Bool
    ) -> CHA2DS2VAResult {
        var score = 0
        if heartFailure { score += 1 }
        if hypertension { score += 1 }
        if age75Plus {
            score += 2
        } else if age65To74 {
            score += 1
        }
        if diabetes { score += 1 }
        if strokeOrTIA { score += 2 }
        if vascularDisease { score += 1 }

        if score == 0 {
            return CHA2DS2VAResult(
                score: score,
                headline: "Niedriges Thromboembolie-Risiko",
                recommendation: "Keine dauerhafte orale Antikoagulation indiziert (ESC 2024: Geschlecht wird im CHA₂DS₂-VA nicht mehr als eigener Punkt gewertet).",
                severity: .low
            )
        } else if score == 1 {
            return CHA2DS2VAResult(
                score: score,
                headline: "Moderates Risiko – OAK erwägen",
                recommendation: "Orale Antikoagulation (bevorzugt DOAK) sollte erwogen werden (Klasse IIa). Blutungsrisiko-Faktoren gezielt optimieren.",
                severity: .moderate
            )
        } else {
            return CHA2DS2VAResult(
                score: score,
                headline: "Klare Indikation zur Antikoagulation",
                recommendation: "Dauerhafte orale Antikoagulation indiziert (Klasse I, bevorzugt DOAK; bei mechanischer Klappe / moderat-schwerer Mitralstenose VKA).",
                severity: .high
            )
        }
    }

    // MARK: 2. Wells-Score Lungenembolie (LAE)

    struct WellsPEResult {
        let score: Double
        let headline: String
        let recommendation: String
        let severity: Severity
    }

    static func wellsPE(
        dvtSigns: Bool,
        peMostLikely: Bool,
        hrOver100: Bool,
        immobilizationOrSurgery: Bool,
        previousDVTOrPE: Bool,
        hemoptysis: Bool,
        malignancy: Bool
    ) -> WellsPEResult {
        var score = 0.0
        if dvtSigns { score += 3.0 }
        if peMostLikely { score += 3.0 }
        if hrOver100 { score += 1.5 }
        if immobilizationOrSurgery { score += 1.5 }
        if previousDVTOrPE { score += 1.5 }
        if hemoptysis { score += 1.0 }
        if malignancy { score += 1.0 }

        if score <= 4.0 {
            return WellsPEResult(
                score: score,
                headline: "LAE unwahrscheinlich (≤ 4,0 Punkte)",
                recommendation: "Hochsensitive D-Dimere bestimmen (altersadjustierter Grenzwert > 50 J.: Alter × 10 µg/l). Bei negativem D-Dimer ist eine LAE sicher ausgeschlossen.",
                severity: .low
            )
        } else {
            return WellsPEResult(
                score: score,
                headline: "LAE wahrscheinlich (> 4,0 Punkte)",
                recommendation: "Kein D-Dimer-Ausschluss! Direkt CT-Angiografie (CT-PA) anstreben und bis zum Ausschluss therapeutische Antikoagulation erwägen (bei Instabilität: Bedside-Echo & Lyse prüfen).",
                severity: .critical
            )
        }
    }

    // MARK: 3. Wells-Score TVT

    struct WellsDVTResult {
        let score: Int
        let headline: String
        let recommendation: String
        let severity: Severity
    }

    static func wellsDVT(
        activeCancer: Bool,
        paralysisOrImmobilization: Bool,
        bedriddenOrMajorSurgery: Bool,
        localizedTenderness: Bool,
        entireLegSwollen: Bool,
        calfSwellingOver3cm: Bool,
        pittingEdema: Bool,
        collateralVeins: Bool,
        previousDVT: Bool,
        alternativeDiagnosisLikely: Bool
    ) -> WellsDVTResult {
        var score = 0
        if activeCancer { score += 1 }
        if paralysisOrImmobilization { score += 1 }
        if bedriddenOrMajorSurgery { score += 1 }
        if localizedTenderness { score += 1 }
        if entireLegSwollen { score += 1 }
        if calfSwellingOver3cm { score += 1 }
        if pittingEdema { score += 1 }
        if collateralVeins { score += 1 }
        if previousDVT { score += 1 }
        if alternativeDiagnosisLikely { score -= 2 }

        if score < 2 {
            return WellsDVTResult(
                score: score,
                headline: "TVT unwahrscheinlich (< 2 Punkte)",
                recommendation: "D-Dimere bestimmen (altersadjustiert > 50 J.). Bei negativem Ergebnis TVT ausgeschlossen; bei positivem Ergebnis Kompressionssonografie.",
                severity: .low
            )
        } else {
            return WellsDVTResult(
                score: score,
                headline: "TVT wahrscheinlich (≥ 2 Punkte)",
                recommendation: "Direkt Kompressionssonografie der Beinvenen durchführen. Bei verzögerter Diagnostik und niedrigem Blutungsrisiko Antikoagulation bereits starten.",
                severity: .high
            )
        }
    }

    // MARK: 4. CRB-65 (Ambulant erworbene Pneumonie)

    struct CRB65Result {
        let score: Int
        let headline: String
        let recommendation: String
        let severity: Severity
    }

    static func crb65(confusion: Bool, rr30Plus: Bool, lowBP: Bool, age65Plus: Bool) -> CRB65Result {
        let score = [confusion, rr30Plus, lowBP, age65Plus].filter { $0 }.count
        switch score {
        case 0:
            return CRB65Result(
                score: score,
                headline: "Niedriges Risiko (0 Punkte)",
                recommendation: "Ambulante Therapie möglich – vorausgesetzt SpO₂ ≥ 92 %, stabile Begleiterkrankungen und sichere häusliche Versorgung.",
                severity: .low
            )
        case 1, 2:
            return CRB65Result(
                score: score,
                headline: "Erhöhtes Risiko (\(score) Punkt\(score == 1 ? "" : "e"))",
                recommendation: "Stationäre Aufnahme und kalkulierte Antibiose empfohlen; engmaschige Überwachung von SpO₂, Laktat und Kreislauf.",
                severity: .moderate
            )
        default:
            return CRB65Result(
                score: score,
                headline: "Hohes Letalitätsrisiko (\(score) Punkte)",
                recommendation: "Sofortige stationäre Aufnahme, frühzeitige IMC-/ITS-Evaluation, Blutkulturen + kalkulierte i.v.-Antibiose ohne Zeitverlust.",
                severity: .critical
            )
        }
    }

    // MARK: 5. qSOFA & GCS

    struct QSOFAResult {
        let score: Int
        let headline: String
        let recommendation: String
        let severity: Severity
    }

    static func qsofa(rr22Plus: Bool, bpSys100OrLess: Bool, alteredMentalStatus: Bool) -> QSOFAResult {
        let score = [rr22Plus, bpSys100OrLess, alteredMentalStatus].filter { $0 }.count
        if score >= 2 {
            return QSOFAResult(
                score: score,
                headline: "Positiver qSOFA (≥ 2 Punkte) – Sepsis-Alarm!",
                recommendation: "Hohes Risiko für Organdysfunktion und Letalität! Sofort BGA/Laktat, 2×2 Blutkulturen, Fokussuche, Vollelektrolytlösung und kalkulierte i.v.-Antibiose im 1-Stunden-Bundle.",
                severity: .critical
            )
        } else {
            return QSOFAResult(
                score: score,
                headline: "qSOFA \(score)/3 – Sepsis nicht ausgeschlossen",
                recommendation: "Ein qSOFA < 2 schließt eine Sepsis niemals aus! Bei Infektverdacht weiter Vitalverlauf, NEWS2, Laktat und Organwerte prüfen.",
                severity: score == 1 ? .moderate : .low
            )
        }
    }

    // MARK: 6. BGA-Helfer (Anionenlücke + Albumin-Korrektur + Winter-Formel)

    struct BGACalcResult {
        let anionGap: Double
        let correctedAnionGap: Double
        let winterLow: Double
        let winterHigh: Double
        let interpretation: String
        let severity: Severity
    }

    static func bgaAnionGapAndWinter(sodium: Double, chloride: Double, bicarb: Double, albuminGPerDL: Double) -> BGACalcResult {
        let ag = sodium - (chloride + bicarb)
        let corrAG = ag + 2.5 * (4.0 - albuminGPerDL)
        let expectedPCO2 = 1.5 * bicarb + 8.0
        let winterLow = max(0, expectedPCO2 - 2.0)
        let winterHigh = expectedPCO2 + 2.0

        let interpretation: String
        let severity: Severity
        if corrAG > 12.0 {
            interpretation = "Erhöhte Anionenlücke (HAGMA > 12 mmol/l): Denke an KUSMAUL / GOLDMARK – Laktatazidose, Ketoazidose, Urämie, Intoxikation."
            severity = corrAG >= 18.0 ? .critical : .high
        } else {
            interpretation = "Normale Anionenlücke (8–12 mmol/l): Bei metabolischer Azidose an Bikarbonatverlust (Diarrhö, RTA) oder hyperchlorämische Azidose (NaCl 0,9 %) denken."
            severity = .low
        }

        return BGACalcResult(
            anionGap: ag,
            correctedAnionGap: corrAG,
            winterLow: winterLow,
            winterHigh: winterHigh,
            interpretation: interpretation,
            severity: severity
        )
    }

    // MARK: 7. Korrigiertes Kalzium & Korrigiertes Natrium

    static func correctedCalcium(measuredCalciumMmolL: Double, albuminGPerDL: Double) -> Double {
        // Standard Payne formula: Ca_corr (mmol/l) = Ca + 0.02 * (40 - Albumin_g/l) = Ca + 0.2 * (4.0 - Albumin_g/dl)
        measuredCalciumMmolL + 0.2 * (4.0 - albuminGPerDL)
    }

    static func correctedSodium(measuredSodiumMmolL: Double, glucoseMgPerDL: Double) -> Double {
        guard glucoseMgPerDL > 100.0 else { return measuredSodiumMmolL }
        // Katz estimate: use a single coefficient across the input range.
        return measuredSodiumMmolL + 1.6 * ((glucoseMgPerDL - 100.0) / 100.0)
    }

    // MARK: 8. QTc-Rechner (Bazett & Fridericia)

    struct QTcResult {
        let bazettMs: Double
        let fridericiaMs: Double
        let headline: String
        let recommendation: String
        let severity: Severity
    }

    static func qtc(qtMs: Double, heartRateBPM: Double) -> QTcResult {
        let safeHR = max(20.0, min(260.0, heartRateBPM))
        let rrSec = 60.0 / safeHR
        let bazett = qtMs / sqrt(rrSec)
        let fridericia = qtMs / cbrt(rrSec)
        // Use Fridericia at extreme HR (<60 or >100), Bazett otherwise for clinical severity
        let primary = (safeHR < 60 || safeHR > 100) ? fridericia : bazett

        if primary >= 500.0 {
            return QTcResult(
                bazettMs: bazett,
                fridericiaMs: fridericia,
                headline: "Kritisch verlängert (≥ 500 ms) – Torsade-Gefahr!",
                recommendation: "QT-verlängernde Medikamente sofort pausieren, K⁺ (> 4,0 mmol/l) & Mg²⁺ (> 1,0 mmol/l) ausgleichen und Monitorüberwachung einleiten.",
                severity: .critical
            )
        } else if primary >= 470.0 {
            return QTcResult(
                bazettMs: bazett,
                fridericiaMs: fridericia,
                headline: "Verlängerte QTc-Zeit",
                recommendation: "Medikationsliste prüfen (z. B. Haloperidol, Amiodaron, Makrolide, Ciprofloxacin, Ondansetron) und Elektrolyte kontrollieren.",
                severity: .high
            )
        } else if primary >= 450.0 {
            return QTcResult(
                bazettMs: bazett,
                fridericiaMs: fridericia,
                headline: "Grenzwertig (♂ > 450 ms, ♀ > 460 ms)",
                recommendation: "Bei Gabe weiterer QT-verlängernder Medikamente Kontroll-EKG einplanen.",
                severity: .moderate
            )
        } else {
            return QTcResult(
                bazettMs: bazett,
                fridericiaMs: fridericia,
                headline: "Normwertige QTc-Zeit",
                recommendation: "Keine akute QTc-Verlängerung. Bei HF < 60 oder > 100/min ist die Fridericia-Formel verlässlicher als Bazett.",
                severity: .low
            )
        }
    }

    // MARK: 9. Gewichtsbezogene Dosierung (mg/kg)

    struct WeightDoseResult {
        let singleDoseMg: Double
        let dailyDoseMg: Double
    }

    static func weightBasedDose(weightKg: Double, mgPerKg: Double, dosesPerDay: Int) -> WeightDoseResult {
        let single = max(0, weightKg) * max(0, mgPerKg)
        let daily = single * Double(max(1, dosesPerDay))
        return WeightDoseResult(singleDoseMg: single, dailyDoseMg: daily)
    }
}
