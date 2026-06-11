//
//  Models.swift
//  Molttrack
//
//  Shared data contract: enums, value-type Codable models and the AppData root
//  aggregate that is persisted as a single JSON document. iOS 14 safe.
//

import SwiftUI

// MARK: - Track level

enum TrackLevel: String, Codable, CaseIterable, Identifiable {
    case perBird, perGroup
    var id: String { rawValue }
    var displayName: String { self == .perBird ? "Per Bird" : "Per Group" }
    var subtitle: String {
        self == .perBird ? "Track each hen by ring/ID" : "Track whole flocks together"
    }
    var icon: String { self == .perBird ? "bird.fill" : "square.stack.3d.up.fill" }
    /// The default for a newly created entity.
    var defaultIsGroup: Bool { self == .perGroup }
}

// MARK: - Recovery speed (drives the lay-pause engine)

enum RecoverySpeed: String, Codable, CaseIterable, Identifiable {
    case fast, moderate, slow
    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
    /// Baseline no-lay window in days for a typical molt.
    var basePauseDays: Int {
        switch self {
        case .fast: return 28
        case .moderate: return 49
        case .slow: return 70
        }
    }
    var color: Color {
        switch self {
        case .fast: return Theme.laying
        case .moderate: return Theme.accent
        case .slow: return Theme.danger
        }
    }
}

// MARK: - Breed (typical molt characteristics)

enum Breed: String, Codable, CaseIterable, Identifiable {
    case leghorn, rhodeIslandRed, plymouthRock, australorp, orpington
    case sussex, wyandotte, easterEgger, marans, mixed, other
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leghorn: return "Leghorn"
        case .rhodeIslandRed: return "Rhode Island Red"
        case .plymouthRock: return "Plymouth Rock"
        case .australorp: return "Australorp"
        case .orpington: return "Orpington"
        case .sussex: return "Sussex"
        case .wyandotte: return "Wyandotte"
        case .easterEgger: return "Easter Egger"
        case .marans: return "Marans"
        case .mixed: return "Mixed Flock"
        case .other: return "Other / Unknown"
        }
    }

    /// Typical full-molt length in weeks for this breed.
    var baseMoltWeeks: Int {
        switch self {
        case .leghorn: return 8
        case .australorp: return 9
        case .rhodeIslandRed, .plymouthRock, .sussex, .easterEgger, .mixed, .other: return 10
        case .wyandotte, .marans: return 11
        case .orpington: return 12
        }
    }

    var recovery: RecoverySpeed {
        switch self {
        case .leghorn, .australorp: return .fast
        case .orpington, .wyandotte: return .slow
        default: return .moderate
        }
    }

    var note: String {
        "≈\(baseMoltWeeks)-week molt · \(recovery.displayName.lowercased()) recovery"
    }
}

// MARK: - Age class (first vs annual molt)

enum AgeClass: String, Codable, CaseIterable, Identifiable {
    case pullet, firstMolt, annual, senior
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pullet: return "Pullet"
        case .firstMolt: return "First Molt"
        case .annual: return "Annual"
        case .senior: return "Senior"
        }
    }
    var subtitle: String {
        switch self {
        case .pullet: return "Under ~16 months"
        case .firstMolt: return "First adult molt (~18 mo)"
        case .annual: return "Mature, yearly molt"
        case .senior: return "3+ years"
        }
    }
    var note: String {
        switch self {
        case .pullet: return "Young pullets often skip a full molt or do a light one — minimal lay impact."
        case .firstMolt: return "The first adult molt can run longer and look more dramatic."
        case .annual: return "Mature hens molt every autumn and pause laying while feathers regrow."
        case .senior: return "Older hens recover more slowly, so the pause runs longer."
        }
    }
    var icon: String {
        switch self {
        case .pullet: return "leaf.fill"
        case .firstMolt: return "sparkles"
        case .annual: return "calendar"
        case .senior: return "clock.arrow.circlepath"
        }
    }

    var weeksAdjust: Int {
        switch self {
        case .pullet: return -2
        case .firstMolt: return 1
        case .annual: return 0
        case .senior: return 2
        }
    }
    var pauseAdjustDays: Int {
        switch self {
        case .pullet: return -14
        case .firstMolt: return 7
        case .annual: return 0
        case .senior: return 14
        }
    }
}

// MARK: - Molt stage (the scale)

enum MoltStage: Int, Codable, CaseIterable, Identifiable {
    case none = 0, onset, neckBack, tail, regrowth, complete
    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .none: return "Not Molting"
        case .onset: return "Onset"
        case .neckBack: return "Neck & Back"
        case .tail: return "Tail Drop"
        case .regrowth: return "Regrowth"
        case .complete: return "Complete"
        }
    }
    var shortName: String {
        switch self {
        case .none: return "None"
        case .onset: return "Onset"
        case .neckBack: return "Neck"
        case .tail: return "Tail"
        case .regrowth: return "Regrow"
        case .complete: return "Done"
        }
    }
    var icon: String {
        switch self {
        case .none: return "checkmark.seal.fill"
        case .onset: return "sparkle"
        case .neckBack: return "wind"
        case .tail: return "leaf.fill"
        case .regrowth: return "arrow.up.heart.fill"
        case .complete: return "checkmark.circle.fill"
        }
    }
    var blurb: String {
        switch self {
        case .none: return "No active molt — feathers are intact."
        case .onset: return "First feathers loosening; appetite may rise."
        case .neckBack: return "Neck and back feathers dropping — the molt is underway."
        case .tail: return "Hard molt: tail and flight feathers go, laying usually pauses."
        case .regrowth: return "Pin feathers pushing through; energy goes to regrowth."
        case .complete: return "Fresh plumage in — hens return to lay."
        }
    }
    /// Position on the 0…1 molt scale.
    var fraction: Double {
        switch self {
        case .none: return 0.0
        case .onset: return 0.12
        case .neckBack: return 0.38
        case .tail: return 0.62
        case .regrowth: return 0.85
        case .complete: return 1.0
        }
    }
    var color: Color {
        switch self {
        case .none: return Theme.laying
        case .onset: return Theme.primaryHi
        case .neckBack: return Theme.primary
        case .tail: return Theme.accent
        case .regrowth: return Theme.accentHi
        case .complete: return Theme.laying
        }
    }
    /// Active molt (feathers actively dropping/regrowing).
    var isActiveMolt: Bool { self != .none && self != .complete }

    /// Stages that make sense to log (excludes the implicit "Not Molting").
    static var loggable: [MoltStage] { [.onset, .neckBack, .tail, .regrowth, .complete] }

    /// The expected lay status when a bird reaches this stage.
    var impliedLayStatus: LayStatus {
        switch self {
        case .none, .complete: return .laying
        case .onset, .neckBack: return .molting
        case .tail, .regrowth: return .paused
        }
    }
}

// MARK: - Lay status

enum LayStatus: String, Codable, CaseIterable, Identifiable {
    case laying, molting, paused, issue
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .laying: return "Laying"
        case .molting: return "Molting"
        case .paused: return "Paused"
        case .issue: return "Issue"
        }
    }
    var color: Color {
        switch self {
        case .laying: return Theme.laying
        case .molting: return Theme.molting
        case .paused: return Theme.pause
        case .issue: return Theme.danger
        }
    }
    var icon: String {
        switch self {
        case .laying: return "checkmark.circle.fill"
        case .molting: return "wind"
        case .paused: return "pause.circle.fill"
        case .issue: return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Models

struct Bird: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var isGroup: Bool = false
    var count: Int = 1                 // birds in this group (1 for a single bird)
    var breed: Breed = .mixed
    var ageClass: AgeClass = .annual
    var currentStage: MoltStage = .none
    var moltStartDate: Date? = nil
    var layStatus: LayStatus = .laying
    var featherScore: Int = 5          // 1…5
    var colorHex: UInt = 0x64748B
    var notes: String = ""
    var createdAt: Date = Date()

    var headcount: Int { isGroup ? max(count, 1) : 1 }
    var isMolting: Bool { currentStage.isActiveMolt }
}

struct StageLog: Identifiable, Codable, Equatable {
    var id = UUID()
    var birdID: UUID
    var stage: MoltStage
    var date: Date = Date()
    var note: String = ""
    var photoFileName: String? = nil
    var featherScore: Int? = nil
}

struct EggEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var birdID: UUID
    var date: Date = Date()
    var count: Int = 0
}

struct FeatherScoreEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var birdID: UUID
    var date: Date = Date()
    var score: Int = 3                 // 1…5
}

struct BoostItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var detail: String = ""
    var isDone: Bool = false
    var createdAt: Date = Date()
}

struct MoltSeason: Identifiable, Codable, Equatable {
    var id = UUID()
    var birdID: UUID
    var year: Int
    var startDate: Date
    var endDate: Date? = nil
    var pauseDays: Int = 0
    var note: String = ""

    /// Length of the molt in weeks (uses end date if finalized, else today).
    var lengthWeeks: Int {
        Formatters.weeksBetween(startDate, endDate ?? Date())
    }
    var isComplete: Bool { endDate != nil }
}

// MARK: - Settings (persisted inside AppData; appearance/reminders use @AppStorage)

struct AppSettings: Codable, Equatable {
    var trackLevel: TrackLevel = .perBird
    var defaultBreed: Breed = .mixed
    var seasonStartDate: Date = Date()
}

// MARK: - Root aggregate (single persisted JSON document)

struct AppData: Codable {
    var schemaVersion: Int = 1
    var settings: AppSettings = AppSettings()
    var birds: [Bird] = []
    var stageLogs: [StageLog] = []
    var eggEntries: [EggEntry] = []
    var featherScores: [FeatherScoreEntry] = []
    var boostItems: [BoostItem] = []
    var seasons: [MoltSeason] = []
}
