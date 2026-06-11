//
//  HistoryView.swift  (Screen 12 — History)
//  Molttrack
//
//  A chronological log of molt stages (and the seasons they belong to) across
//  the flock, newest first. iOS 14 safe.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore
    @State private var scope: UUID? = nil

    private var logs: [StageLog] {
        let all = scope == nil ? store.data.stageLogs : store.data.stageLogs.filter { $0.birdID == scope }
        return all.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScreenScaffold("History", subtitle: "Stage · pause · return") {
            CardView {
                VStack(alignment: .leading, spacing: 6) {
                    Text("SCOPE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Picker("", selection: $scope) {
                        Text("All birds").tag(UUID?.none)
                        ForEach(store.birds) { b in Text(b.name).tag(UUID?.some(b.id)) }
                    }.pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if logs.isEmpty {
                CardView { EmptyStateView(systemImage: "clock.arrow.circlepath", title: "No history yet",
                                          message: "Logged molt stages appear here as a timeline.") }
            }

            ForEach(Array(logs.enumerated()), id: \.element.id) { index, log in
                HStack(alignment: .top, spacing: 12) {
                    // timeline rail
                    VStack(spacing: 0) {
                        Circle().fill(log.stage.color).frame(width: 14, height: 14)
                            .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                        if index < logs.count - 1 {
                            Rectangle().fill(Theme.stroke).frame(width: 2).frame(maxHeight: .infinity)
                        }
                    }
                    .frame(width: 16)

                    CardView {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(store.birdName(log.birdID)).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                                Spacer()
                                Text(Formatters.date(log.date)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            }
                            HStack(spacing: 6) {
                                TagChip(text: log.stage.displayName, color: log.stage.color, filled: true, systemImage: log.stage.icon)
                                if let fs = log.featherScore {
                                    TagChip(text: "Feather \(fs)/5", color: Theme.primary)
                                }
                                if log.photoFileName != nil {
                                    TagChip(text: "Photo", color: Theme.accent, systemImage: "photo")
                                }
                            }
                            if !log.note.isEmpty {
                                Text(log.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            }
                        }
                    }
                    .padding(.bottom, 4)
                }
            }
        }
    }
}
