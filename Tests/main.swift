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
    expect(bundle.pagerScenarios.count >= 10, "Expected >= 10 pager scenarios, found \(bundle.pagerScenarios.count)")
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

    let backupData = try JSONEncoder().encode(StudyProgressBackup(progress: progress))
    let importedBackup = try JSONDecoder().decode(StudyProgressBackup.self, from: backupData)
    let legacyBackup = try JSONDecoder().decode(StudyProgressBackup.self, from: encoded)
    for backup in [importedBackup, legacyBackup] {
        expect(backup.progress.schedules == progress.schedules, "Backup must preserve card schedules")
        expect(backup.progress.lessonNotes == progress.lessonNotes, "Backup must preserve notes")
        expect(backup.progress.completedLessonIDs == progress.completedLessonIDs, "Backup must preserve completed lessons")
    }
    let invalidBackups = [
        "{}",
        #"{"completedLessonIDs":[],"schedules":{}}"#,
        #"{"format":"de.klinikstart.study-progress","version":1,"progress":{}}"#,
        #"{"format":"de.klinikstart.study-progress","version":99,"progress":{}}"#
    ]
    for invalid in invalidBackups {
        let backup = try? JSONDecoder().decode(StudyProgressBackup.self, from: Data(invalid.utf8))
        expect(backup == nil, "Reject empty, incomplete, and unsupported backup files")
    }

    for width in [280.0, 300.0, 390.0, 450.0] {
        let scale = ECGPaperScale(displayWidth: width)
        let startMM = ECGPaperScale.calibrationWidth
        let startFraction = startMM * scale.pointsPerMillimetre / width
        let nextGridLine = (startMM + 1) * scale.pointsPerMillimetre / width
        let nextMajorLine = (startMM + 5) * scale.pointsPerMillimetre / width
        let gridTime = scale.traceTime(at: startMM + 1) - scale.traceTime(at: startMM)
        expect(abs(gridTime - 0.04) < 1e-9, "One ECG paper millimetre must represent 40 ms")
        expect(abs(ECGPaperScale.intervalSeconds(between: startFraction, and: nextGridLine) - gridTime) < 1e-9,
               "Caliper and small grid boxes must agree across display widths")
        expect(abs(ECGPaperScale.intervalSeconds(between: startFraction, and: nextMajorLine) - 0.2) < 1e-9,
               "One large ECG grid box must represent 200 ms")
    }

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
    expect(abs(corrNa - 136.4) < 0.01, "Corrected sodium failed")
    let naAt400 = ClinicalCalculators.correctedSodium(measuredSodiumMmolL: 130, glucoseMgPerDL: 400)
    let naAt401 = ClinicalCalculators.correctedSodium(measuredSodiumMmolL: 130, glucoseMgPerDL: 401)
    expect(abs(naAt400 - 134.8) < 0.001 && abs(naAt401 - naAt400 - 0.016) < 0.001,
           "Corrected sodium must not jump at 400 mg/dL")
    expect(ClinicalCalculators.correctedSodium(measuredSodiumMmolL: 130, glucoseMgPerDL: 100) == 130,
           "Baseline glucose requires no sodium correction")

    let qtc = ClinicalCalculators.qtc(qtMs: 480, heartRateBPM: 60)
    expect(abs(qtc.bazettMs - 480.0) < 0.1 && abs(qtc.fridericiaMs - 480.0) < 0.1 && qtc.severity == .high, "QTc calculation failed")

    let dose = ClinicalCalculators.weightBasedDose(weightKg: 80, mgPerKg: 1.0, dosesPerDay: 2)
    expect(abs(dose.singleDoseMg - 80.0) < 0.01 && abs(dose.dailyDoseMg - 160.0) < 0.01, "Weight dose calculation failed")

    // 7. Verify Pager, Daily Challenge, 4-Week Heatmap & Weak-Spot Radar
    progress.recordPagerResult(scenarioID: bundle.pagerScenarios[0].id, priorityExact: true, phoneOrderCorrect: true, at: now)
    expect(progress.completedPagerIDs.count == 1 && progress.pagerPerfectCount == 1, "Pager tracking failed")

    let dailyA = StudyProgress.dailyChallenge(in: bundle, for: now)
    let dailyB = StudyProgress.dailyChallenge(in: bundle, for: now)
    expect(dailyA != nil && dailyA?.ecgDrill.id == dailyB?.ecgDrill.id && dailyA?.quizQuestion.id == dailyB?.quizQuestion.id, "Daily challenge should be deterministic per day")
    progress.markDailyChallengeCompleted(at: now)
    expect(progress.isDailyChallengeDone(at: now), "Daily challenge completion flag failed")

    let heatmap = progress.heatmapDays(endingAt: now, count: 28)
    expect(heatmap.count == 28 && heatmap.last?.isToday == true && (heatmap.last?.intensity ?? 0) > 0, "28-day heatmap failed")

    let spots = progress.weakSpots(in: bundle)
    expect(!spots.isEmpty, "Weak-spot radar should surface the missed drill from test step 4")

    print("OK · Verified \(bundle.phases.count) phases, \(bundle.lessonsByID.count) lessons, \(bundle.allDeckCards.count) flashcards, \(bundle.allQuestions.count) quiz questions, \(bundle.cases.count) clinical cases, \(bundle.pagerScenarios.count) pager scenarios, \(bundle.drills.count) blind drills (\(ECGPreset.allCases.count) ECG presets), \(bundle.referenceCategories.count) Kitteltasche categories, and 9 clinical calculators.")
} catch {
    fputs("TEST ERROR: \(error)\n", stderr)
    exit(1)
}
