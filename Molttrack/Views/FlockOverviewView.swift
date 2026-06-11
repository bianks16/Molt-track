//
//  FlockOverviewView.swift  (Screen 08 — Flock Overview)
//  Molttrack
//
//  How many birds are in molt right now and what share is still laying.
//  iOS 14 safe.
//

import SwiftUI

struct FlockOverviewView: View {
    @EnvironmentObject var store: AppStore

    private var statusData: [ChartDatum] {
        [
            ChartDatum(label: "Laying", value: Double(headcount(.laying)), color: Theme.laying),
            ChartDatum(label: "Molting", value: Double(headcount(.molting)), color: Theme.molting),
            ChartDatum(label: "Paused", value: Double(headcount(.paused)), color: Theme.pause),
            ChartDatum(label: "Issue", value: Double(headcount(.issue)), color: Theme.danger)
        ].filter { $0.value > 0 }
    }

    var body: some View {
        ScreenScaffold("Flock Overview", subtitle: "Who's laying, who's molting") {
            HStack(spacing: 10) {
                StatTile(value: "\(store.totalHeadcount)", label: "total birds", systemImage: "bird.fill", tint: Theme.primary)
                StatTile(value: Formatters.percent(store.percentLaying), label: "laying now", systemImage: "checkmark.circle.fill", tint: Theme.laying)
            }
            HStack(spacing: 10) {
                StatTile(value: "\(store.moltingHeadcount)", label: "in molt", systemImage: "wind", tint: Theme.molting)
                StatTile(value: "\(store.pausedHeadcount)", label: "paused", systemImage: "pause.circle.fill", tint: Theme.pause)
            }

            CardView {
                VStack(spacing: 14) {
                    SectionHeader(title: "Lay status split", systemImage: "chart.pie.fill")
                    if store.totalHeadcount == 0 {
                        EmptyStateView(systemImage: "bird", title: "No birds yet",
                                       message: "Add birds to see the flock split.")
                    } else {
                        DonutChartView(data: statusData, size: 150,
                                       centerTitle: Formatters.percent(store.percentLaying),
                                       centerSubtitle: "laying")
                        ChartLegend(items: statusData, unit: "")
                    }
                }
            }

            SectionHeader(title: "Currently molting", systemImage: "wind")
            if store.moltingBirds.isEmpty {
                CardView { EmptyStateView(systemImage: "checkmark.seal", title: "No active molts",
                                          message: "Every bird is out of molt right now.") }
            }
            ForEach(store.moltingBirds) { bird in
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: bird.isGroup ? "square.stack.3d.up.fill" : "bird.fill")
                                .foregroundColor(Color(hex: bird.colorHex))
                            Text(bird.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            TagChip(text: bird.currentStage.displayName, color: bird.currentStage.color)
                        }
                        MoltStageScale(stage: bird.currentStage, showLabels: false, height: 24)
                        Text("Returns \(Formatters.date(store.forecast(for: bird).expectedReturnDate))")
                            .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    }
                }
            }
        }
    }

    private func headcount(_ status: LayStatus) -> Int {
        store.data.birds.filter { $0.layStatus == status }.reduce(0) { $0 + $1.headcount }
    }
}
