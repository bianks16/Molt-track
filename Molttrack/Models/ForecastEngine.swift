//
//  ForecastEngine.swift
//  Molttrack
//
//  The unique value of Molt Track: from breed + age + current stage + start
//  date, estimate how long a hen pauses laying and when she returns to lay.
//  A deterministic, explainable heuristic — no ML, no network. iOS 14 safe.
//

import Foundation

struct MoltForecast {
    var hasStarted: Bool
    var startDate: Date
    var totalMoltWeeks: Int
    var weeksElapsed: Int
    var weeksRemaining: Int
    var pauseDays: Int
    var expectedReturnDate: Date
    var progress: Double            // 0…1 along the molt scale
    var severity: Severity
    var summary: String

    enum Severity: String {
        case light = "Light", moderate = "Moderate", hard = "Hard"
        var pauseWeeksLabel: String { self.rawValue + " molt" }
    }

    var pauseWeeks: Int { Int((Double(pauseDays) / 7.0).rounded()) }
    var isComplete: Bool { weeksRemaining <= 0 && hasStarted && progress >= 1.0 }

    /// Build a forecast for a bird as of `today`.
    static func make(for bird: Bird, today: Date = Date()) -> MoltForecast {
        let cal = Calendar.current
        let stage = bird.currentStage

        let totalWeeks = max(bird.breed.baseMoltWeeks + bird.ageClass.weeksAdjust, 4)
        let pauseDays = max(bird.breed.recovery.basePauseDays + bird.ageClass.pauseAdjustDays, 7)

        let start = bird.moltStartDate ?? today
        let hasStarted = bird.moltStartDate != nil && stage != .none

        // Severity from the total pause window.
        let severity: Severity = pauseDays <= 30 ? .light : (pauseDays <= 55 ? .moderate : .hard)

        // Two estimates of when laying resumes, then blend.
        let baselineReturn = cal.date(byAdding: .day, value: pauseDays, to: start) ?? today
        let stageRemainingDays = Int((Double(pauseDays) * (1.0 - stage.fraction)).rounded())
        let refinedReturn = cal.date(byAdding: .day, value: stageRemainingDays, to: today) ?? today

        let returnDate: Date
        let progress: Double
        switch stage {
        case .none:
            returnDate = baselineReturn       // a projection if molt were to start now
            progress = 0
        case .complete:
            returnDate = today
            progress = 1.0
        default:
            // average the calendar baseline with the stage-refined estimate
            let blended = (baselineReturn.timeIntervalSince1970 + refinedReturn.timeIntervalSince1970) / 2
            returnDate = Date(timeIntervalSince1970: blended)
            progress = stage.fraction
        }

        let weeksElapsed = max(Formatters.weeksBetween(start, today), 0)
        let weeksRemaining = stage == .complete ? 0 : max(Formatters.weeksBetween(today, returnDate), 0)

        let summary = buildSummary(bird: bird, stage: stage, severity: severity,
                                   totalWeeks: totalWeeks, pauseDays: pauseDays,
                                   weeksRemaining: weeksRemaining, returnDate: returnDate)

        return MoltForecast(hasStarted: hasStarted, startDate: start,
                            totalMoltWeeks: totalWeeks, weeksElapsed: weeksElapsed,
                            weeksRemaining: weeksRemaining, pauseDays: pauseDays,
                            expectedReturnDate: returnDate, progress: progress,
                            severity: severity, summary: summary)
    }

    private static func buildSummary(bird: Bird, stage: MoltStage, severity: Severity,
                                     totalWeeks: Int, pauseDays: Int,
                                     weeksRemaining: Int, returnDate: Date) -> String {
        let who = bird.isGroup ? bird.name : bird.name
        let pauseWk = Int((Double(pauseDays) / 7.0).rounded())
        switch stage {
        case .none:
            return "No molt logged yet. A typical \(bird.breed.displayName) molt runs about \(totalWeeks) weeks with a ~\(pauseWk)-week lay pause."
        case .complete:
            return "Molt complete — \(who) should be back in lay. Watch for the first fresh eggs."
        default:
            let wk = weeksRemaining == 0 ? "any day now" : "about \(weeksRemaining) more week\(weeksRemaining == 1 ? "" : "s")"
            return "\(severity.pauseWeeksLabel) — expect \(wk) of reduced or paused laying. Eggs should return around \(Formatters.date(returnDate))."
        }
    }
}
