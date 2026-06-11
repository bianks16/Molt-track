//
//  CompareSeasonsView.swift  (Screen 09 — Compare Seasons)
//  Molttrack
//
//  Year-over-year molts: how long each season ran and how long laying paused.
//  iOS 14 safe.
//

import SwiftUI

struct CompareSeasonsView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedBirdID: UUID? = nil

    private var birdsWithSeasons: [Bird] {
        store.birds.filter { !store.seasons(for: $0.id).isEmpty }
    }
    private var bird: Bird? {
        if let id = selectedBirdID { return store.bird(id) }
        return birdsWithSeasons.first ?? store.birds.first
    }

    var body: some View {
        ScreenScaffold("Compare Seasons", subtitle: "Molt year over year") {
            if store.seasons.isEmpty {
                CardView { EmptyStateView(systemImage: "arrow.left.arrow.right", title: "No seasons recorded",
                                          message: "Log a molt onset and we'll track the season for year-over-year comparison.") }
            } else {
                CardView {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("BIRD / GROUP").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        Picker("", selection: Binding(
                            get: { bird?.id ?? store.birds.first!.id },
                            set: { selectedBirdID = $0 }
                        )) {
                            ForEach(store.birds) { b in Text(b.name).tag(b.id) }
                        }.pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if let bird = bird {
                    let seasons = store.seasons(for: bird.id).sorted { $0.startDate < $1.startDate }

                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Molt length vs pause", systemImage: "chart.bar.fill")
                            if seasons.isEmpty {
                                EmptyStateView(systemImage: "tray", title: "No seasons",
                                               message: "This bird has no recorded seasons yet.")
                            } else {
                                GroupedBarChartView(groups: seasons.map {
                                    GroupedBarChartView.Group(label: "\($0.year)",
                                                              a: Double($0.lengthWeeks),
                                                              b: Double(max($0.pauseDays / 7, 0)))
                                }, aColor: Theme.primary, bColor: Theme.accent)
                                HStack(spacing: 16) {
                                    legendDot(Theme.primary, "Molt length (wk)")
                                    legendDot(Theme.accent, "Pause (wk)")
                                    Spacer()
                                }
                            }
                        }
                    }

                    ForEach(seasons.reversed()) { season in
                        seasonRow(season)
                    }
                }
            }
        }
    }

    private func legendDot(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(c).frame(width: 9, height: 9)
            Text(t).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
    }

    private func seasonRow(_ s: MoltSeason) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(s.year) season").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    TagChip(text: s.isComplete ? "Complete" : "Ongoing",
                            color: s.isComplete ? Theme.laying : Theme.accent, filled: true)
                }
                HStack(spacing: 10) {
                    metric("\(s.lengthWeeks)w", "length", Theme.primary)
                    metric("\(max(s.pauseDays / 7, 0))w", "pause", Theme.accent)
                    metric(Formatters.dayMonth(s.startDate), "started", Theme.textSecondary)
                }
                if !s.note.isEmpty {
                    Text(s.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private func metric(_ value: String, _ label: String, _ tint: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.heading(15)).foregroundColor(tint)
            Text(label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(tint.opacity(0.10)))
    }
}
