//
//  AppStore.swift
//  Molttrack
//
//  The single source of truth (@EnvironmentObject). Holds AppData, exposes
//  uniform CRUD for every entity and the cross-screen derived calculations
//  (flock overview, forecasts, egg series) so numbers stay identical
//  everywhere. iOS 14 safe.
//

import SwiftUI

final class AppStore: ObservableObject {
    @Published private(set) var data: AppData

    private let persistence = PersistenceManager.shared
    private let photos = PhotoStore.shared

    init() {
        self.data = persistence.load()
    }

    // MARK: - Generic CRUD helpers

    private func upsert<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        if let i = data[keyPath: keyPath].firstIndex(where: { $0.id == item.id }) {
            data[keyPath: keyPath][i] = item
        } else {
            data[keyPath: keyPath].append(item)
        }
        save()
    }

    private func remove<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        data[keyPath: keyPath].removeAll { $0.id == item.id }
        save()
    }

    // MARK: - Settings

    var settings: AppSettings { data.settings }
    func updateSettings(_ s: AppSettings) { data.settings = s; save() }
    func setTrackLevel(_ level: TrackLevel) { data.settings.trackLevel = level; save() }
    func setDefaultBreed(_ b: Breed) { data.settings.defaultBreed = b; save() }
    func setSeasonStart(_ d: Date) { data.settings.seasonStartDate = d; save() }

    // MARK: - Collections (sorted views)

    var birds: [Bird] { data.birds.sorted { $0.createdAt < $1.createdAt } }
    var boostItems: [BoostItem] { data.boostItems.sorted { $0.createdAt < $1.createdAt } }
    var seasons: [MoltSeason] { data.seasons.sorted { $0.startDate > $1.startDate } }

    func bird(_ id: UUID?) -> Bird? { guard let id = id else { return nil }; return data.birds.first { $0.id == id } }
    func birdName(_ id: UUID?) -> String { bird(id)?.name ?? "Unknown" }

    func stageLogs(for birdID: UUID) -> [StageLog] {
        data.stageLogs.filter { $0.birdID == birdID }.sorted { $0.date > $1.date }
    }
    func eggEntries(for birdID: UUID) -> [EggEntry] {
        data.eggEntries.filter { $0.birdID == birdID }.sorted { $0.date > $1.date }
    }
    func featherScores(for birdID: UUID) -> [FeatherScoreEntry] {
        data.featherScores.filter { $0.birdID == birdID }.sorted { $0.date < $1.date }
    }
    func seasons(for birdID: UUID) -> [MoltSeason] {
        data.seasons.filter { $0.birdID == birdID }.sorted { $0.startDate > $1.startDate }
    }
    /// Stage logs that carry a photo, newest first (Photo Timeline).
    func photoLogs(for birdID: UUID) -> [StageLog] {
        data.stageLogs.filter { $0.birdID == birdID && $0.photoFileName != nil }.sorted { $0.date > $1.date }
    }
    var allPhotoLogs: [StageLog] {
        data.stageLogs.filter { $0.photoFileName != nil }.sorted { $0.date > $1.date }
    }

    // MARK: - Bird CRUD

    func addBird(_ b: Bird) { upsert(b, \.birds) }
    func updateBird(_ b: Bird) { upsert(b, \.birds) }

    func deleteBird(_ b: Bird) {
        // remove photos owned by this bird's logs
        for log in data.stageLogs where log.birdID == b.id {
            photos.delete(named: log.photoFileName)
        }
        data.stageLogs.removeAll { $0.birdID == b.id }
        data.eggEntries.removeAll { $0.birdID == b.id }
        data.featherScores.removeAll { $0.birdID == b.id }
        data.seasons.removeAll { $0.birdID == b.id }
        remove(b, \.birds)
    }

    // MARK: - Stage logging (drives stage, lay status, molt start & seasons)

    func logStage(for bird: Bird, stage: MoltStage, date: Date,
                  note: String, photoFileName: String?, featherScore: Int?) {
        let log = StageLog(birdID: bird.id, stage: stage, date: date, note: note,
                           photoFileName: photoFileName, featherScore: featherScore)
        data.stageLogs.append(log)

        var b = bird
        b.currentStage = stage
        b.layStatus = stage.impliedLayStatus
        if let fs = featherScore {
            b.featherScore = fs
            data.featherScores.append(FeatherScoreEntry(birdID: bird.id, date: date, score: fs))
        }

        if stage.isActiveMolt {
            if b.moltStartDate == nil { b.moltStartDate = date }
            openSeasonIfNeeded(birdID: b.id, start: b.moltStartDate ?? date)
        } else if stage == .complete {
            finalizeOpenSeason(birdID: b.id, end: date)
        } else if stage == .none {
            b.moltStartDate = nil
        }

        if let i = data.birds.firstIndex(where: { $0.id == b.id }) { data.birds[i] = b }
        save()
    }

    private func openSeasonIfNeeded(birdID: UUID, start: Date) {
        let hasOpen = data.seasons.contains { $0.birdID == birdID && $0.endDate == nil }
        guard !hasOpen else { return }
        let yr = Calendar.current.component(.year, from: start)
        let pause = bird(birdID).map { MoltForecast.make(for: $0).pauseDays } ?? 49
        data.seasons.append(MoltSeason(birdID: birdID, year: yr, startDate: start,
                                       endDate: nil, pauseDays: pause))
    }

    private func finalizeOpenSeason(birdID: UUID, end: Date) {
        guard let i = data.seasons.firstIndex(where: { $0.birdID == birdID && $0.endDate == nil }) else { return }
        data.seasons[i].endDate = end
        data.seasons[i].pauseDays = max(Formatters.daysBetween(data.seasons[i].startDate, end), 0)
    }

    func deleteStageLog(_ log: StageLog) {
        photos.delete(named: log.photoFileName)
        remove(log, \.stageLogs)
    }

    // MARK: - Manual lay-status override (issue flag)

    func setLayStatus(_ bird: Bird, _ status: LayStatus) {
        var b = bird; b.layStatus = status; upsert(b, \.birds)
    }

    // MARK: - Feather score

    func setFeatherScore(_ bird: Bird, _ score: Int, date: Date = Date()) {
        var b = bird; b.featherScore = score; upsert(b, \.birds)
        data.featherScores.append(FeatherScoreEntry(birdID: bird.id, date: date, score: score))
        save()
    }

    // MARK: - Egg entries

    func saveEgg(_ e: EggEntry) { upsert(e, \.eggEntries) }
    func deleteEgg(_ e: EggEntry) { remove(e, \.eggEntries) }

    // MARK: - Boost checklist

    func addBoost(_ b: BoostItem) { upsert(b, \.boostItems) }
    func updateBoost(_ b: BoostItem) { upsert(b, \.boostItems) }
    func toggleBoost(_ b: BoostItem) { var c = b; c.isDone.toggle(); upsert(c, \.boostItems) }
    func deleteBoost(_ b: BoostItem) { remove(b, \.boostItems) }
    func resetBoostDefaults() { data.boostItems = SampleData.defaultBoostItems(); save() }

    // MARK: - Seasons

    func saveSeason(_ s: MoltSeason) { upsert(s, \.seasons) }
    func deleteSeason(_ s: MoltSeason) { remove(s, \.seasons) }

    // MARK: - Forecast

    func forecast(for bird: Bird) -> MoltForecast { MoltForecast.make(for: bird) }

    /// The soonest expected return-to-lay date among molting birds (for reminders).
    var soonestReturnDate: Date? {
        let dates = data.birds.filter { $0.isMolting }.map { MoltForecast.make(for: $0).expectedReturnDate }
        return dates.min()
    }

    // MARK: - Flock overview (derived)

    var totalHeadcount: Int { data.birds.reduce(0) { $0 + $1.headcount } }

    var moltingBirds: [Bird] { birds.filter { $0.isMolting } }
    var moltingEntityCount: Int { data.birds.filter { $0.isMolting }.count }

    var moltingHeadcount: Int {
        data.birds.filter { $0.isMolting }.reduce(0) { $0 + $1.headcount }
    }
    var layingHeadcount: Int {
        data.birds.filter { $0.layStatus == .laying }.reduce(0) { $0 + $1.headcount }
    }
    var pausedHeadcount: Int {
        data.birds.filter { $0.layStatus == .paused }.reduce(0) { $0 + $1.headcount }
    }
    var issueCount: Int { data.birds.filter { $0.layStatus == .issue }.count }

    var percentLaying: Double {
        guard totalHeadcount > 0 else { return 0 }
        return Double(layingHeadcount) / Double(totalHeadcount) * 100
    }

    /// Recommended feed protein % given the current molt load.
    var recommendedProteinPct: Int {
        guard totalHeadcount > 0 else { return 16 }
        let ratio = Double(moltingHeadcount) / Double(totalHeadcount)
        if ratio <= 0 { return 16 }
        return min(16 + Int((ratio * 5).rounded()), 20)
    }

    var boostProgress: Double {
        guard !data.boostItems.isEmpty else { return 0 }
        return Double(data.boostItems.filter { $0.isDone }.count) / Double(data.boostItems.count) * 100
    }

    /// Birds needing attention (molting / paused / flagged) — drives tab badge.
    var attentionCount: Int { data.birds.filter { $0.isMolting || $0.layStatus == .issue }.count }

    // MARK: - Egg series (dip & recovery)

    /// Daily egg totals for the last `days` days (oldest → newest).
    /// Pass a birdID to scope to one bird/group, or nil for the whole flock.
    func eggSeries(for birdID: UUID?, days: Int = 14) -> [(date: Date, count: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let source = birdID == nil ? data.eggEntries : data.eggEntries.filter { $0.birdID == birdID }
        return (0..<days).reversed().map { offset -> (Date, Int) in
            let day = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            let total = source.filter { cal.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.count }
            return (day, total)
        }
    }

    /// Expected eggs/day when fully laying (used as the baseline in the dip chart).
    func expectedDailyEggs(for birdID: UUID?) -> Int {
        if let id = birdID, let b = bird(id) { return b.isGroup ? b.headcount : 1 }
        return data.birds.reduce(0) { $0 + ($1.isGroup ? $1.headcount : 1) }
    }

    // MARK: - Lifecycle

    private func save() { persistence.save(data) }
    func flush() { persistence.flush(data) }

    func exportBackup() -> URL? { persistence.exportData(data) }

    func resetToSampleData() {
        photos.clearAll()
        data = SampleData.make()
        persistence.saveNow(data)
        objectWillChange.send()
    }

    func wipeAll() {
        photos.clearAll()
        data = AppData()
        persistence.saveNow(data)
        objectWillChange.send()
    }
}
