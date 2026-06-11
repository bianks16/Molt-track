//
//  BirdDetailView.swift
//  Molttrack
//
//  A single bird/group: stage scale, forecast, quick actions and links into the
//  stage log, feather score, photos and egg entries. iOS 14 safe.
//

import SwiftUI

struct BirdDetailView: View {
    @EnvironmentObject var store: AppStore
    let birdID: UUID

    @State private var showStageLog = false
    @State private var showEditor = false

    private var bird: Bird? { store.bird(birdID) }

    var body: some View {
        Group {
            if let bird = bird {
                ScreenScaffold(bird.name, subtitle: bird.isGroup ? "\(bird.headcount) birds · \(bird.breed.displayName)" : bird.breed.displayName) {
                    snapshot(bird)
                    actions(bird)
                    forecastCard(bird)
                    layStatusCard(bird)
                    stageLogSection(bird)
                    photosSection(bird)
                    eggsSection(bird)
                    if !bird.notes.isEmpty {
                        CardView {
                            VStack(alignment: .leading, spacing: 4) {
                                SectionHeader(title: "Notes", systemImage: "note.text")
                                Text(bird.notes).font(Theme.body()).foregroundColor(Theme.textSecondary)
                            }
                        }
                    }
                }
                .sheet(isPresented: $showStageLog) { StageLogView(initialBird: bird).environmentObject(store) }
                .sheet(isPresented: $showEditor) { BirdEditorSheet(bird: bird).environmentObject(store) }
            } else {
                EmptyStateView(systemImage: "bird", title: "Bird removed", message: "This bird no longer exists.")
                    .featherScreen()
            }
        }
    }

    // MARK: Sections

    private func snapshot(_ bird: Bird) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    TagChip(text: bird.layStatus.displayName, color: bird.layStatus.color, filled: true, systemImage: bird.layStatus.icon)
                    TagChip(text: bird.ageClass.displayName, color: Theme.primary)
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "leaf.fill").font(.system(size: 11)).foregroundColor(Theme.primary)
                        Text("\(bird.featherScore)/5").font(Theme.caption()).foregroundColor(Theme.textPrimary)
                    }
                }
                MoltStageScale(stage: bird.currentStage)
                HStack(spacing: 8) {
                    Image(systemName: bird.currentStage.icon).foregroundColor(bird.currentStage.color)
                    Text(bird.currentStage.blurb).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private func actions(_ bird: Bird) -> some View {
        HStack(spacing: 10) {
            ActionButton(title: "Log Stage", systemImage: "wind", kind: .boost) { showStageLog = true }
            ActionButton(title: "Edit", systemImage: "pencil", kind: .secondary) { showEditor = true }
        }
    }

    private func forecastCard(_ bird: Bird) -> some View {
        let f = store.forecast(for: bird)
        return CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Lay pause forecast", systemImage: "calendar.badge.clock")
                HStack(spacing: 10) {
                    metric("\(f.pauseWeeks)w", "pause", Theme.pause)
                    metric(bird.currentStage.isActiveMolt ? "\(f.weeksRemaining)w" : "—", "remaining", Theme.primary)
                    metric(Formatters.dayMonth(f.expectedReturnDate), "returns", Theme.laying)
                }
                Text(f.summary).font(Theme.body()).foregroundColor(Theme.textSecondary)
            }
        }
    }

    private func layStatusCard(_ bird: Bird) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Lay status", subtitle: "Override if something's off", systemImage: "stethoscope")
                Picker("", selection: Binding(
                    get: { bird.layStatus },
                    set: { store.setLayStatus(bird, $0) }
                )) {
                    ForEach(LayStatus.allCases) { Text($0.displayName).tag($0) }
                }.pickerStyle(SegmentedPickerStyle())
            }
        }
    }

    private func stageLogSection(_ bird: Bird) -> some View {
        let logs = store.stageLogs(for: bird.id)
        return CardView {
            VStack(alignment: .leading, spacing: 8) {
                NavigationLink(destination: HistoryView()) {
                    HStack {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(Theme.primary)
                        Text("Stage log").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Text("\(logs.count)").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textSecondary)
                    }
                }.buttonStyle(PlainButtonStyle())
                ForEach(logs.prefix(4)) { log in
                    HStack(spacing: 8) {
                        Circle().fill(log.stage.color).frame(width: 8, height: 8)
                        Text(log.stage.displayName).font(Theme.caption()).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Text(Formatters.dayMonth(log.date)).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    }
                }
                if logs.isEmpty { Text("No stages logged yet.").font(Theme.caption()).foregroundColor(Theme.textSecondary) }
            }
        }
    }

    private func photosSection(_ bird: Bird) -> some View {
        let photos = store.photoLogs(for: bird.id)
        return Group {
            if !photos.isEmpty {
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        NavigationLink(destination: PhotoTimelineView()) {
                            HStack {
                                Image(systemName: "photo.on.rectangle.angled").foregroundColor(Theme.primary)
                                Text("Photo timeline").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textSecondary)
                            }
                        }.buttonStyle(PlainButtonStyle())
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(photos.prefix(8)) { log in
                                    VStack(spacing: 4) {
                                        if let img = PhotoStore.shared.loadImage(named: log.photoFileName) {
                                            Image(uiImage: img).resizable().scaledToFill()
                                                .frame(width: 110, height: 110).clipped()
                                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
                                        }
                                        Text(log.stage.shortName).font(Theme.caption(9)).foregroundColor(Theme.textSecondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func eggsSection(_ bird: Bird) -> some View {
        let series = store.eggSeries(for: bird.id, days: 14)
        let hasData = series.contains { $0.count > 0 }
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                NavigationLink(destination: EggDipView()) {
                    HStack {
                        Image(systemName: "oval.portrait.fill").foregroundColor(Theme.accent)
                        Text("Egg production").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textSecondary)
                    }
                }.buttonStyle(PlainButtonStyle())
                if hasData {
                    LineChartView(values: series.map { Double($0.count) }, tint: Theme.accent,
                                  baseline: Double(store.expectedDailyEggs(for: bird.id)), height: 110)
                } else {
                    Text("No egg entries yet for this bird.").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private func metric(_ value: String, _ label: String, _ tint: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.heading(16)).foregroundColor(tint)
            Text(label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(tint.opacity(0.10)))
    }
}
