//
//  RootTabView.swift
//  Molttrack
//
//  Main app shell: custom tab bar + per-tab NavigationView stacks. The Insights
//  and More tabs are hub screens linking the remaining views. iOS 14 safe.
//

import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab: AppTab = .board

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .board:    stack { MoltBoardView() }
                case .eggs:     stack { EggDipView() }
                case .boost:    stack { ProteinBoostView() }
                case .insights: stack { InsightsHubView() }
                case .more:     stack { MoreHubView() }
                }
            }
            CustomTabBar(selection: $tab, badge: store.attentionCount)
        }
    }

    private func stack<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        NavigationView { content() }
            .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Reusable navigation row (card style)

struct NavRow<Destination: View>: View {
    let icon: String
    let title: String
    var subtitle: String = ""
    var tint: Color = Theme.primary
    var badge: Int = 0
    let destination: Destination

    init(icon: String, title: String, subtitle: String = "", tint: Color = Theme.primary,
         badge: Int = 0, @ViewBuilder destination: () -> Destination) {
        self.icon = icon; self.title = title; self.subtitle = subtitle
        self.tint = tint; self.badge = badge; self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11).fill(tint.opacity(0.16)).frame(width: 42, height: 42)
                    Image(systemName: icon).foregroundColor(tint).font(.system(size: 18, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    if !subtitle.isEmpty {
                        Text(subtitle).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer()
                if badge > 0 { TagChip(text: "\(badge)", color: Theme.danger, filled: true) }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textSecondary)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Insights hub

struct InsightsHubView: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        ScreenScaffold("Insights", subtitle: "Forecasts, recovery & reports") {
            CardView {
                HStack {
                    ProgressRing(progress: store.percentLaying, size: 60, lineWidth: 7, tint: Theme.laying)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Flock laying rate").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        Text("\(store.layingHeadcount)/\(store.totalHeadcount) in lay")
                            .font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                        Text("\(store.moltingEntityCount) in molt now")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                }
            }
            VStack(spacing: 12) {
                NavRow(icon: "calendar.badge.clock", title: "Lay Pause Forecast",
                       subtitle: "Pause length & return-to-lay dates", tint: Theme.accent) { ForecastView() }
                NavRow(icon: "chart.bar.fill", title: "Flock Overview",
                       subtitle: "\(Formatters.percent(store.percentLaying)) laying", tint: Theme.laying) { FlockOverviewView() }
                NavRow(icon: "star.leadinghalf.filled", title: "Feather Score",
                       subtitle: "Plumage recovery 1–5", tint: Theme.primary) { FeatherScoreView() }
                NavRow(icon: "arrow.left.arrow.right", title: "Compare Seasons",
                       subtitle: "Year-over-year molts", tint: Theme.info) { CompareSeasonsView() }
                NavRow(icon: "photo.on.rectangle.angled", title: "Photo Timeline",
                       subtitle: "\(store.allPhotoLogs.count) photos", tint: Theme.primaryActive) { PhotoTimelineView() }
                NavRow(icon: "doc.text.fill", title: "Reports",
                       subtitle: "Export a PDF summary", tint: Theme.accent) { ReportsView() }
                NavRow(icon: "clock.arrow.circlepath", title: "History",
                       subtitle: "Stage, pause & return log", tint: Theme.textSecondary) { HistoryView() }
            }
        }
    }
}

// MARK: - More hub

struct MoreHubView: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        ScreenScaffold("More", subtitle: "Reminders, settings & data") {
            SectionHeader(title: "Stay on top of it", systemImage: "bell.fill")
            VStack(spacing: 12) {
                NavRow(icon: "bell.badge.fill", title: "Reminders",
                       subtitle: "Check stage · add protein · lay return", tint: Theme.accent) { RemindersView() }
                NavRow(icon: "gearshape.fill", title: "Settings",
                       subtitle: "Theme, track level, backup", tint: Theme.primary) { SettingsView() }
            }

            SectionHeader(title: "About", systemImage: "info.circle.fill")
            CardView {
                VStack(alignment: .leading, spacing: 8) {
                    aboutRow("App", "Molt Track")
                    aboutRow("Version", "1.0")
                    aboutRow("Mode", "Offline · No account")
                    Text("Molt Track explains the autumn slowdown: log a molt stage and it forecasts the lay pause and when hens return to lay — all on this device.")
                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private func aboutRow(_ l: String, _ v: String) -> some View {
        HStack { Text(l).font(Theme.body()).foregroundColor(Theme.textSecondary)
            Spacer(); Text(v).font(Theme.body()).foregroundColor(Theme.textPrimary) }
    }
}
