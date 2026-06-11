//
//  FeatherScoreView.swift  (Screen 07 — Feather Score)
//  Molttrack
//
//  Rate plumage 1–5 per bird and watch recovery climb back over time.
//  iOS 14 safe.
//

import SwiftUI

struct FeatherScoreView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedBirdID: UUID? = nil
    @State private var newScore: Int = 3
    @State private var toast: String? = nil

    private var bird: Bird? {
        if let id = selectedBirdID { return store.bird(id) }
        return store.birds.first
    }

    var body: some View {
        ScreenScaffold("Feather Score", subtitle: "Plumage recovery, 1–5") {
            if store.birds.isEmpty {
                CardView { EmptyStateView(systemImage: "star.leadinghalf.filled", title: "No birds yet",
                                          message: "Add a bird to score its plumage.") }
            } else {
                CardView {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("BIRD / GROUP").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        Picker("", selection: Binding(
                            get: { bird?.id ?? store.birds.first!.id },
                            set: { selectedBirdID = $0; newScore = store.bird($0)?.featherScore ?? 3 }
                        )) {
                            ForEach(store.birds) { b in Text(b.name).tag(b.id) }
                        }.pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if let bird = bird {
                    if let t = toast { ToastBar(text: t) }

                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                SectionHeader(title: "Current score", systemImage: "leaf.fill")
                                Spacer()
                                Text("\(bird.featherScore)/5").font(Theme.title(20)).foregroundColor(Theme.primary)
                            }
                            FeatherScorePicker(score: $newScore)
                            ActionButton(title: "Save Score", systemImage: "checkmark") {
                                store.setFeatherScore(bird, newScore)
                                flash("Feather score saved")
                            }
                        }
                    }

                    let history = store.featherScores(for: bird.id)
                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Recovery trend", subtitle: "\(history.count) records",
                                          systemImage: "chart.line.uptrend.xyaxis")
                            if history.count < 2 {
                                EmptyStateView(systemImage: "chart.line.uptrend.xyaxis", title: "Not enough data",
                                               message: "Save a few scores over time to see recovery.")
                            } else {
                                LineChartView(values: history.map { Double($0.score) },
                                              labels: history.enumerated().map { $0.offset % max(history.count / 5, 1) == 0 ? Formatters.dayMonth($0.element.date) : "" },
                                              tint: Theme.primary)
                                    .frame(height: 150)
                                Text("Scale 1 (rough) → 5 (full plumage)").font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                            }
                        }
                    }
                }
            }
        }
        .onAppear { if newScore == 3 { newScore = bird?.featherScore ?? 3 } }
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { withAnimation { toast = nil } }
    }
}
