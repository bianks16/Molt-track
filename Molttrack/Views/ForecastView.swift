//
//  ForecastView.swift  (Screen 04 — Lay Pause Forecast)
//  Molttrack
//
//  Per-bird forecast: how long laying pauses and when hens return to lay, with
//  an explanation of how breed + age + stage drive the estimate. iOS 14 safe.
//

import SwiftUI

struct ForecastView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScreenScaffold("Lay Pause Forecast", subtitle: "When do the eggs come back?") {
            if store.birds.isEmpty {
                CardView { EmptyStateView(systemImage: "calendar.badge.clock", title: "Nothing to forecast",
                                          message: "Add a bird and log a molt stage to see a forecast.") }
            }

            if let soon = store.soonestReturnDate {
                CardView {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Theme.warmGlow).frame(width: 54, height: 54)
                            Image(systemName: "calendar.badge.clock").font(.system(size: 22, weight: .bold))
                                .foregroundColor(Theme.accent)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Next flock return to lay").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            Text(Formatters.date(soon)).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                            Text(Formatters.relativeDays(to: soon)).font(Theme.caption(11)).foregroundColor(Theme.accent)
                        }
                        Spacer()
                    }
                }
            }

            ForEach(store.birds) { bird in
                ForecastCard(bird: bird)
            }
        }
    }
}

struct ForecastCard: View {
    @EnvironmentObject var store: AppStore
    let bird: Bird
    @State private var showHow = false

    private var f: MoltForecast { store.forecast(for: bird) }

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: bird.isGroup ? "square.stack.3d.up.fill" : "bird.fill")
                        .foregroundColor(Color(hex: bird.colorHex))
                    Text(bird.name).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    TagChip(text: f.severity.rawValue, color: severityColor, filled: true)
                }

                MoltStageScale(stage: bird.currentStage)

                HStack(spacing: 10) {
                    metric("\(f.pauseWeeks)w", "pause", Theme.pause)
                    metric(bird.currentStage.isActiveMolt ? "\(f.weeksRemaining)w" : "—", "remaining", Theme.primary)
                    metric(Formatters.dayMonth(f.expectedReturnDate), "returns", Theme.laying)
                }

                Text(f.summary).font(Theme.body()).foregroundColor(Theme.textSecondary)

                Button(action: { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showHow.toggle() } }) {
                    HStack(spacing: 4) {
                        Image(systemName: showHow ? "chevron.down" : "chevron.right").font(.system(size: 11, weight: .bold))
                        Text("How we estimate this").font(Theme.caption()).foregroundColor(Theme.primary)
                    }
                }
                .buttonStyle(PlainButtonStyle())

                if showHow {
                    VStack(alignment: .leading, spacing: 5) {
                        howRow("Breed", "\(bird.breed.displayName) · ~\(bird.breed.baseMoltWeeks)-wk molt")
                        howRow("Recovery", "\(bird.breed.recovery.displayName) · base \(bird.breed.recovery.basePauseDays)d pause")
                        howRow("Age", "\(bird.ageClass.displayName) · \(signed(bird.ageClass.pauseAdjustDays))d adjust")
                        howRow("Stage", "\(bird.currentStage.displayName) · \(Int(bird.currentStage.fraction * 100))% through")
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                }
            }
        }
    }

    private var severityColor: Color {
        switch f.severity {
        case .light: return Theme.laying
        case .moderate: return Theme.accent
        case .hard: return Theme.danger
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

    private func howRow(_ l: String, _ v: String) -> some View {
        HStack {
            Text(l).font(Theme.caption()).foregroundColor(Theme.textSecondary).frame(width: 70, alignment: .leading)
            Text(v).font(Theme.caption()).foregroundColor(Theme.textPrimary)
            Spacer()
        }
    }

    private func signed(_ n: Int) -> String { n >= 0 ? "+\(n)" : "\(n)" }
}
