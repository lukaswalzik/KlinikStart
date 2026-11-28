import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("TEST FAILED: \(message)\n", stderr)
        exit(1)
    }
}

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: check-core <ContentDirectory>\n", stderr)
    exit(1)
}

let contentURL = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)

do {
    let bundle = try CurriculumBundle.load(from: contentURL)

    // 1. Structural checks
    expect(bundle.phases.count == 6, "Expected 6 phases, found \(bundle.phases.count)")
    expect(bundle.allLessonSummaries.count == 36, "Expected 36 lessons, found \(bundle.allLessonSummaries.count)")
    expect(bundle.lessonsByID.count == 36, "Expected 36 loaded lesson JSON files, found \(bundle.lessonsByID.count)")
    expect(bundle.cases.count == 12, "Expected 12 clinical cases, found \(bundle.cases.count)")
    expect(bundle.drills.count >= 42, "Expected >= 42 diagnostic drills, found \(bundle.drills.count)")
    expect(bundle.referenceCategories.count >= 6, "Expected >= 6 Kitteltasche categories, found \(bundle.referenceCategories.count)")
    expect(bundle.allDeckCards.count >= 200, "Expected >= 200 flashcards, found \(bundle.allDeckCards.count)")
    expect(bundle.allQuestions.count >= 100, "Expected >= 100 quiz questions, found \(bundle.allQuestions.count)")

    // Verify all 16 ECG presets are covered in ECG drills
    let ecgDrillPresets = Set(bundle.drills(for: .ecg).compactMap(\.ecgPreset))
    for preset in ECGPreset.allCases {
        expect(ecgDrillPresets.contains(preset.rawValue), "Missing ECG drill for preset \(preset.rawValue)")
    }
    expect(bundle.drills(for: .bga).count >= 13, "Expected >= 13 BGA drills")
    expect(bundle.drills(for: .lab).count >= 13, "Expected >= 13 Labor drills")

    // 2. Verify every lesson has complete content
    for summary in bundle.allLessonSummaries {
        guard let lesson = bundle.lessonsByID[summary.id] else {
            expect(false, "Missing lesson \(summary.id)")
            exit(1)
        }
        expect(!lesson.clinicalHook.isEmpty, "Empty clinicalHook in \(lesson.id)")
        expect(!lesson.objective.isEmpty, "Empty objective in \(lesson.id)")
        expect(lesson.redFlags.count >= 1, "Missing redFlags in \(lesson.id)")
        expect(lesson.sections.count >= 2, "Too few sections in \(lesson.id)")
        expect(lesson.questions.count >= 3, "Expected >= 3 questions in \(lesson.id)")
        expect(lesson.cards.count >= 5, "Expected >= 5 cards in \(lesson.id)")
    }

    // 3. Verify SM-2 spaced repetition engine
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let firstGood = CardSchedule.next(after: .good, previous: nil, at: now)
    expect(firstGood.intervalDays == 2.0, "First good should schedule 2 days")
    expect(firstGood.repetitions == 1, "First good should have 1 repetition")

    let secondGood = CardSchedule.next(after: .good, previous: firstGood, at: now)
    expect(secondGood.intervalDays == 5.0, "Second good should schedule 5 days")

    let thirdGood = CardSchedule.next(after: .good, previous: secondGood, at: now)
    expect(thirdGood.intervalDays >= 10.0, "Third good should grow interval")

    let lapsed = CardSchedule.next(after: .again, previous: thirdGood, at: now)
    expect(lapsed.intervalDays == 0, "Again should reset interval to 0")
    expect(lapsed.repetitions == 0, "Again should reset repetitions to 0")
    expect(lapsed.lapses == 1, "Again should increment lapses")

    // 4. Verify StudyProgress workflow + drill mastery
    var progress = StudyProgress()
    let firstLesson = bundle.allLessonSummaries[0]
    expect(progress.nextRecommendedLesson(in: bundle)?.id == firstLesson.id, "First recommended lesson mismatch")
    expect(progress.dueCards(in: bundle, at: now).isEmpty, "No cards should be due before completing a lesson")

    progress.markLessonCompleted(firstLesson.id, at: now)
    expect(progress.currentStreak(at: now) == 1, "Streak should be 1 after completing a lesson")
    let due = progress.dueCards(in: bundle, at: now)
    expect(due.count == (bundle.lessonsByID[firstLesson.id]?.cards.count ?? 0), "Due cards should match first lesson cards")

    progress.rateCard(due[0].id, as: .good, at: now)
    expect(progress.reviewsToday(at: now) == 1, "Reviews today should be 1")
    expect(progress.dueCards(in: bundle, at: now).count == due.count - 1, "Rated good card should leave due queue")

    progress.recordDrillResult(drillID: bundle.drills[0].id, isCorrect: true, at: now)
    progress.recordDrillResult(drillID: bundle.drills[1].id, isCorrect: false, at: now)
    expect(progress.solvedDrillIDs.count == 1, "Expected 1 solved drill")
    expect(progress.drillAccuracyPercent == 50, "Expected 50% drill accuracy")

    progress.setNote("Haus-SOP: Metoprolol erst nach RR-Check", for: firstLesson.id)
    expect(progress.lessonNotes[firstLesson.id] != nil, "Lesson note should be stored")

    // 5. Persistence round-trip + backward compatibility with v2.0.0 JSON (without drill/note keys)
    let encoded = try JSONEncoder().encode(progress)
    let decoded = try JSONDecoder().decode(StudyProgress.self, from: encoded)
    expect(decoded.completedLessonIDs == progress.completedLessonIDs, "Round-trip completedLessonIDs mismatch")
    expect(decoded.solvedDrillIDs == progress.solvedDrillIDs, "Round-trip solvedDrillIDs mismatch")
    expect(decoded.lessonNotes == progress.lessonNotes, "Round-trip lessonNotes mismatch")

    let legacyV200JSON = """
    {"completedLessonIDs":["ecg-basics"],"completedCaseIDs":[],"quizBestScores":{},"schedules":{},"flaggedCardIDs":[],"activeDays":["2026-11-28"],"dailyReviewCounts":{},"dailyCardGoal":15,"hasSeenOnboarding":true}
    """.data(using: .utf8)!
    let migrated = try JSONDecoder().decode(StudyProgress.self, from: legacyV200JSON)
    expect(migrated.completedLessonIDs.contains("ecg-basics"), "Legacy v2.0.0 migration failed")
    expect(migrated.solvedDrillIDs.isEmpty && migrated.drillAttempts == 0, "Legacy v2.0.0 drill defaults mismatch")
    expect(migrated.lessonNotes.isEmpty, "Legacy v2.0.0 lessonNotes default mismatch")

    // 6. Verify all ClinicalCalculators formulas & cutoffs
    let cha = ClinicalCalculators.cha2ds2va(heartFailure: true, hypertension: true, age75Plus: true, diabetes: false, strokeOrTIA: false, vascularDisease: false, age65To74: true)
    expect(cha.score == 4 && cha.severity == .high, "CHA2DS2-VA mutual-exclusion age scoring failed (got \(cha.score))")

    let wpe = ClinicalCalculators.wellsPE(dvtSigns: true, peMostLikely: false, hrOver100: true, immobilizationOrSurgery: false, previousDVTOrPE: false, hemoptysis: false, malignancy: false)
    expect(abs(wpe.score - 4.5) < 0.001 && wpe.severity == .critical, "Wells PE scoring failed")

    let wdvt = ClinicalCalculators.wellsDVT(activeCancer: true, paralysisOrImmobilization: false, bedriddenOrMajorSurgery: true, localizedTenderness: false, entireLegSwollen: false, calfSwellingOver3cm: false, pittingEdema: false, collateralVeins: false, previousDVT: false, alternativeDiagnosisLikely: true)
    expect(wdvt.score == 0 && wdvt.severity == .low, "Wells DVT -2 alternative failed")

    let crb = ClinicalCalculators.crb65(confusion: true, rr30Plus: true, lowBP: true, age65Plus: false)
    expect(crb.score == 3 && crb.severity == .critical, "CRB-65 scoring failed")

    let qs = ClinicalCalculators.qsofa(rr22Plus: true, bpSys100OrLess: true, alteredMentalStatus: false)
    expect(qs.score == 2 && qs.severity == .critical, "qSOFA scoring failed")

    let bga = ClinicalCalculators.bgaAnionGapAndWinter(sodium: 136, chloride: 100, bicarb: 12, albuminGPerDL: 2.0)
    expect(abs(bga.anionGap - 24.0) < 0.01 && abs(bga.correctedAnionGap - 29.0) < 0.01, "Anion gap / albumin correction failed")
    expect(abs(bga.winterLow - 24.0) < 0.01 && abs(bga.winterHigh - 28.0) < 0.01, "Winter formula failed")

    let corrCa = ClinicalCalculators.correctedCalcium(measuredCalciumMmolL: 2.0, albuminGPerDL: 2.5)
    expect(abs(corrCa - 2.3) < 0.001, "Corrected calcium failed")

    let corrNa = ClinicalCalculators.correctedSodium(measuredSodiumMmolL: 130, glucoseMgPerDL: 500)
    expect(abs(corrNa - 139.6) < 0.01, "Corrected sodium failed")

    let qtc = ClinicalCalculators.qtc(qtMs: 480, heartRateBPM: 60)
    expect(abs(qtc.bazettMs - 480.0) < 0.1 && abs(qtc.fridericiaMs - 480.0) < 0.1 && qtc.severity == .high, "QTc calculation failed")

    let dose = ClinicalCalculators.weightBasedDose(weightKg: 80, mgPerKg: 1.0, dosesPerDay: 2)
    expect(abs(dose.singleDoseMg - 80.0) < 0.01 && abs(dose.dailyDoseMg - 160.0) < 0.01, "Weight dose calculation failed")

    print("OK · Verified \(bundle.phases.count) phases, \(bundle.lessonsByID.count) lessons, \(bundle.allDeckCards.count) flashcards, \(bundle.allQuestions.count) quiz questions, \(bundle.cases.count) clinical cases, \(bundle.drills.count) blind drills (\(ECGPreset.allCases.count) ECG presets), \(bundle.referenceCategories.count) Kitteltasche categories, and 9 clinical calculators.")
} catch {
    fputs("TEST ERROR: \(error)\n", stderr)
    exit(1)
}
