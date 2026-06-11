//
//  PhotoTimelineView.swift  (Screen 10 — Photo Timeline)
//  Molttrack
//
//  A bird's molt photos in order, each tagged with its stage and date.
//  iOS 14 safe.
//

import SwiftUI

struct PhotoTimelineView: View {
    @EnvironmentObject var store: AppStore
    @State private var scope: UUID? = nil      // nil = all birds

    private var logs: [StageLog] {
        scope == nil ? store.allPhotoLogs : store.photoLogs(for: scope!)
    }

    var body: some View {
        ScreenScaffold("Photo Timeline", subtitle: "Watch the molt unfold") {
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
                CardView { EmptyStateView(systemImage: "photo.on.rectangle.angled", title: "No photos yet",
                                          message: "Add a photo when you log a molt stage to build the timeline.") }
            }

            ForEach(logs) { log in
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        StoredPhoto(fileName: log.photoFileName, height: 220)
                        HStack {
                            Image(systemName: log.stage.icon).foregroundColor(log.stage.color)
                            Text(log.stage.displayName).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text(Formatters.date(log.date)).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        }
                        Text(store.birdName(log.birdID)).font(Theme.caption()).foregroundColor(Theme.primary)
                        if !log.note.isEmpty {
                            Text(log.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        }
                    }
                }
            }
        }
    }
}
