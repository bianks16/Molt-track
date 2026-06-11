//
//  SampleData.swift
//  Molttrack
//
//  Seed data so the app is alive on first launch and after "Reset Sample Data".
//  Deterministic (dates are relative to now). iOS 14 safe.
//

import Foundation

enum SampleData {

    private static func daysAgo(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -n, to: Date()) ?? Date()
    }
    private static func year(_ d: Date) -> Int {
        Calendar.current.component(.year, from: d)
    }

    static func make() -> AppData {
        var data = AppData()
        data.settings = AppSettings(trackLevel: .perBird, defaultBreed: .mixed,
                                    seasonStartDate: daysAgo(30))

        // MARK: Birds

        var henrietta = Bird(name: "Henrietta", isGroup: false, count: 1,
                             breed: .rhodeIslandRed, ageClass: .annual,
                             currentStage: .tail, moltStartDate: daysAgo(25),
                             layStatus: .paused, featherScore: 2,
                             colorHex: 0xB45309, notes: "Reliable layer, hard molter.")
        var goldie = Bird(name: "Goldie", isGroup: false, count: 1,
                          breed: .australorp, ageClass: .firstMolt,
                          currentStage: .regrowth, moltStartDate: daysAgo(40),
                          layStatus: .paused, featherScore: 3,
                          colorHex: 0x475569, notes: "First adult molt.")
        let pip = Bird(name: "Pip", isGroup: false, count: 1,
                       breed: .leghorn, ageClass: .annual,
                       currentStage: .none, moltStartDate: nil,
                       layStatus: .laying, featherScore: 5,
                       colorHex: 0x22C55E, notes: "Still laying daily.")
        var flock = Bird(name: "Back Run Flock", isGroup: true, count: 8,
                         breed: .mixed, ageClass: .annual,
                         currentStage: .onset, moltStartDate: daysAgo(8),
                         layStatus: .molting, featherScore: 4,
                         colorHex: 0x64748B, notes: "Mixed hens sharing the back run.")

        data.birds = [henrietta, goldie, pip, flock]

        // MARK: Stage logs

        data.stageLogs = [
            StageLog(birdID: henrietta.id, stage: .onset, date: daysAgo(25), note: "Loose neck feathers.", featherScore: 4),
            StageLog(birdID: henrietta.id, stage: .neckBack, date: daysAgo(18), note: "Neck & back dropping fast.", featherScore: 3),
            StageLog(birdID: henrietta.id, stage: .tail, date: daysAgo(6), note: "Tail feathers gone, eggs stopped.", featherScore: 2),

            StageLog(birdID: goldie.id, stage: .onset, date: daysAgo(40), note: "Started molting.", featherScore: 4),
            StageLog(birdID: goldie.id, stage: .neckBack, date: daysAgo(30), note: "Neck bare.", featherScore: 3),
            StageLog(birdID: goldie.id, stage: .tail, date: daysAgo(18), note: "Hard molt.", featherScore: 2),
            StageLog(birdID: goldie.id, stage: .regrowth, date: daysAgo(6), note: "Lots of pin feathers.", featherScore: 3),

            StageLog(birdID: flock.id, stage: .onset, date: daysAgo(8), note: "Feathers showing up around the run.", featherScore: 4)
        ]

        // MARK: Feather score history (recovery trend)

        data.featherScores = [
            FeatherScoreEntry(birdID: henrietta.id, date: daysAgo(25), score: 4),
            FeatherScoreEntry(birdID: henrietta.id, date: daysAgo(18), score: 3),
            FeatherScoreEntry(birdID: henrietta.id, date: daysAgo(6), score: 2),
            FeatherScoreEntry(birdID: goldie.id, date: daysAgo(40), score: 4),
            FeatherScoreEntry(birdID: goldie.id, date: daysAgo(18), score: 2),
            FeatherScoreEntry(birdID: goldie.id, date: daysAgo(6), score: 3),
            FeatherScoreEntry(birdID: goldie.id, date: daysAgo(1), score: 4)
        ]

        // MARK: Egg entries (the dip & recovery)

        // Flock of 8: from ~7/day down to ~3/day as the molt sets in.
        let flockCounts = [7, 7, 6, 7, 6, 6, 5, 5, 4, 4, 3, 4, 3, 3]
        for (i, c) in flockCounts.enumerated() {
            data.eggEntries.append(EggEntry(birdID: flock.id, date: daysAgo(13 - i), count: c))
        }
        // Pip: steady layer.
        let pipCounts = [1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1]
        for (i, c) in pipCounts.enumerated() {
            data.eggEntries.append(EggEntry(birdID: pip.id, date: daysAgo(13 - i), count: c))
        }
        // Henrietta: dropped to zero during hard molt.
        let henCounts = [1, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]
        for (i, c) in henCounts.enumerated() {
            data.eggEntries.append(EggEntry(birdID: henrietta.id, date: daysAgo(13 - i), count: c))
        }

        // MARK: Seasons

        let lastYearStart = daysAgo(390)
        let lastYearEnd = daysAgo(345)
        data.seasons = [
            // last year's completed molt for Henrietta (for year-over-year compare)
            MoltSeason(birdID: henrietta.id, year: year(lastYearStart), startDate: lastYearStart,
                       endDate: lastYearEnd, pauseDays: 45, note: "Autumn molt."),
            // current open seasons
            MoltSeason(birdID: henrietta.id, year: year(daysAgo(25)), startDate: daysAgo(25),
                       endDate: nil, pauseDays: 49, note: "This season."),
            MoltSeason(birdID: goldie.id, year: year(daysAgo(40)), startDate: daysAgo(40),
                       endDate: nil, pauseDays: 56, note: "First molt."),
            MoltSeason(birdID: flock.id, year: year(daysAgo(8)), startDate: daysAgo(8),
                       endDate: nil, pauseDays: 49, note: "Flock molt.")
        ]

        // MARK: Protein boost checklist (defaults)

        data.boostItems = defaultBoostItems()

        return data
    }

    static func defaultBoostItems() -> [BoostItem] {
        [
            BoostItem(title: "Switch to 18–20% protein feed",
                      detail: "Feathers are ~85% protein. A molt/grower ration speeds regrowth.", isDone: true),
            BoostItem(title: "Offer mealworms or BSF larvae",
                      detail: "A small high-protein daily treat — a handful per few hens."),
            BoostItem(title: "Add scrambled or boiled eggs",
                      detail: "A quick complete-protein boost a few times a week."),
            BoostItem(title: "Limit scratch & corn",
                      detail: "Cut low-protein treats so the overall protein ratio stays high."),
            BoostItem(title: "Free-choice oyster shell",
                      detail: "Keep calcium available for when laying resumes."),
            BoostItem(title: "Reduce stress & handling",
                      detail: "Pin feathers are tender — minimize handling and crowding."),
            BoostItem(title: "Fresh, clean water daily",
                      detail: "Hydration supports feather regrowth and appetite.", isDone: true)
        ]
    }
}
