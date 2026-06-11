//
//  SettingsView.swift  (Screen 14 — Settings)
//  Molttrack
//
//  Theme, track level, default breed, backup/export and data management — all
//  wired to real persistence and behavior. Not a user profile. iOS 14 safe.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore

    @AppStorage("appearance") private var appearanceRaw = AppAppearance.system.rawValue
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true

    @State private var confirm: ConfirmAction?
    @State private var toast: String?
    @State private var shareURL: ShareURL?

    enum ConfirmAction: Int, Identifiable { case reset, wipe; var id: Int { rawValue } }
    struct ShareURL: Identifiable { let id = UUID(); let url: URL }

    var body: some View {
        ScreenScaffold("Settings", subtitle: "Local settings — no account, no cloud") {

            if let t = toast { ToastBar(text: t) }

            // Appearance
            CardView {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Appearance", subtitle: "Applies instantly", systemImage: "paintpalette.fill")
                    Picker("", selection: $appearanceRaw) {
                        ForEach(AppAppearance.allCases) { Text($0.displayName).tag($0.rawValue) }
                    }.pickerStyle(SegmentedPickerStyle())
                }
            }

            // Track level
            CardView {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Track level", subtitle: "Default for new records", systemImage: "rectangle.3.group.fill")
                    Picker("", selection: Binding(
                        get: { store.settings.trackLevel },
                        set: { store.setTrackLevel($0); flash("Track level set to \($0.displayName)") }
                    )) {
                        ForEach(TrackLevel.allCases) { Text($0.displayName).tag($0) }
                    }.pickerStyle(SegmentedPickerStyle())
                    Text(store.settings.trackLevel.subtitle).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }

            // Default breed
            CardView {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Default breed", systemImage: "bird.fill")
                    Picker("", selection: Binding(
                        get: { store.settings.defaultBreed },
                        set: { store.setDefaultBreed($0) }
                    )) {
                        ForEach(Breed.allCases) { Text($0.displayName).tag($0) }
                    }.pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                    Text(store.settings.defaultBreed.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }

            // Backup / export
            CardView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Backup", subtitle: "Export everything as JSON", systemImage: "arrow.up.doc.fill")
                    ActionButton(title: "Export Data", systemImage: "square.and.arrow.up", kind: .secondary) { exportData() }
                }
            }

            // Data & templates
            CardView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Data & Templates", systemImage: "tray.full.fill")
                    ActionButton(title: "Reset Sample Data", systemImage: "arrow.counterclockwise") { confirm = .reset }
                    ActionButton(title: "Replay Onboarding", systemImage: "sparkles", kind: .secondary) {
                        hasCompletedOnboarding = false
                        flash("Onboarding will show on next launch")
                    }
                    ActionButton(title: "Clear All Data", systemImage: "trash", kind: .danger) { confirm = .wipe }
                }
            }

            // About
            CardView {
                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "About", systemImage: "info.circle.fill")
                    aboutRow("App", "Molt Track")
                    aboutRow("Version", "1.0")
                    aboutRow("Mode", "Offline · No account")
                    Text("Molt Track keeps your flock's molt under control — all data stays on this device.")
                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
        .actionSheet(item: $confirm) { action in confirmSheet(action) }
        .sheet(item: $shareURL) { item in ShareSheet(items: [item.url]) }
    }

    // MARK: Helpers

    private func aboutRow(_ l: String, _ v: String) -> some View {
        HStack { Text(l).font(Theme.body()).foregroundColor(Theme.textSecondary)
            Spacer(); Text(v).font(Theme.body()).foregroundColor(Theme.textPrimary) }
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { withAnimation { toast = nil } }
    }

    private func exportData() {
        if let url = store.exportBackup() { shareURL = ShareURL(url: url); flash("Backup ready to share") }
        else { flash("Export failed") }
    }

    private func confirmSheet(_ action: ConfirmAction) -> ActionSheet {
        switch action {
        case .reset:
            return ActionSheet(title: Text("Reset to Sample Data?"),
                               message: Text("This replaces all current data with the demo flock."),
                               buttons: [.destructive(Text("Reset")) { store.resetToSampleData(); flash("Sample data restored") }, .cancel()])
        case .wipe:
            return ActionSheet(title: Text("Clear All Data?"),
                               message: Text("This permanently deletes every bird, log and photo on this device."),
                               buttons: [.destructive(Text("Delete Everything")) { store.wipeAll(); flash("All data cleared") }, .cancel()])
        }
    }
}
