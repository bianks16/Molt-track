//
//  ProteinBoostView.swift  (Screen 05 — Protein Boost)
//  Molttrack
//
//  Protein support for molting birds: a recommended feed-protein % from the
//  current molt load, plus a fully interactive support checklist. iOS 14 safe.
//

import SwiftUI

struct ProteinBoostView: View {
    @EnvironmentObject var store: AppStore
    @State private var newTitle = ""
    @State private var showAdd = false

    var body: some View {
        ScreenScaffold("Protein Boost", subtitle: "Feed the regrowth") {

            // Recommended protein %
            CardView {
                HStack(spacing: 16) {
                    ZStack {
                        Circle().fill(Theme.boostGradient).frame(width: 72, height: 72)
                            .shadow(color: Theme.warmGlow, radius: 10, y: 4)
                        VStack(spacing: 0) {
                            Text("\(store.recommendedProteinPct)%").font(Theme.title(20)).foregroundColor(Theme.boostText)
                        }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Recommended feed protein").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        Text(proteinAdvice).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Text("\(store.moltingHeadcount) of \(store.totalHeadcount) birds molting")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                }
            }

            // Checklist progress
            CardView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        SectionHeader(title: "Support checklist", systemImage: "checklist")
                        Spacer()
                        Text(Formatters.percent(store.boostProgress)).font(Theme.heading(15)).foregroundColor(Theme.accent)
                    }
                    ProgressBar(progress: store.boostProgress, tint: Theme.accent)
                }
            }

            // Items
            ForEach(store.boostItems) { item in
                boostRow(item)
            }

            // Add custom
            if showAdd {
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        LabeledField(label: "New support task", text: $newTitle, placeholder: "e.g. Add sprouted lentils")
                        HStack(spacing: 10) {
                            ActionButton(title: "Add", systemImage: "plus", kind: .boost) { addItem() }
                                .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                                .opacity(newTitle.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                            ActionButton(title: "Cancel", kind: .secondary) { showAdd = false; newTitle = "" }
                        }
                    }
                }
            } else {
                HStack(spacing: 10) {
                    ActionButton(title: "Add Task", systemImage: "plus") { showAdd = true }
                    ActionButton(title: "Reset Defaults", systemImage: "arrow.counterclockwise", kind: .secondary) {
                        withAnimation { store.resetBoostDefaults() }
                    }
                }
            }
        }
    }

    private var proteinAdvice: String {
        store.recommendedProteinPct >= 18 ? "Switch to a molt/grower ration" : "A standard layer ration is fine"
    }

    private func boostRow(_ item: BoostItem) -> some View {
        CardView {
            HStack(alignment: .top, spacing: 12) {
                Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { store.toggleBoost(item) } }) {
                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundColor(item.isDone ? Theme.laying : Theme.textInactive)
                }
                .buttonStyle(PlainButtonStyle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(Theme.heading(15))
                        .foregroundColor(item.isDone ? Theme.textSecondary : Theme.textPrimary)
                        .strikethrough(item.isDone, color: Theme.textSecondary)
                    if !item.detail.isEmpty {
                        Text(item.detail).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer()
                Button(action: { withAnimation { store.deleteBoost(item) } }) {
                    Image(systemName: "trash").font(.system(size: 14)).foregroundColor(Theme.textInactive)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func addItem() {
        let t = newTitle.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        store.addBoost(BoostItem(title: t))
        newTitle = ""; showAdd = false
    }
}
