//
//  EggDipView.swift  (Screen 06 — Egg Dip Log)
//  Molttrack
//
//  Daily egg counts with the dip & recovery line chart vs an expected baseline.
//  Scope to the whole flock or one bird/group; add / edit / delete entries.
//  iOS 14 safe.
//

import SwiftUI

struct EggDipView: View {
    @EnvironmentObject var store: AppStore
    @State private var scope: UUID? = nil          // nil = whole flock
    @State private var editingEntry: EggEntry? = nil
    @State private var showAdd = false

    private var series: [(date: Date, count: Int)] { store.eggSeries(for: scope, days: 14) }
    private var entries: [EggEntry] {
        (scope == nil ? store.birds.flatMap { store.eggEntries(for: $0.id) }
                      : store.eggEntries(for: scope!))
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        ScreenScaffold("Egg Dip Log", subtitle: "Track the drop & recovery") {

            // Scope picker
            CardView {
                VStack(alignment: .leading, spacing: 6) {
                    Text("SCOPE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Picker("", selection: $scope) {
                        Text("Whole flock").tag(UUID?.none)
                        ForEach(store.birds) { b in Text(b.name).tag(UUID?.some(b.id)) }
                    }
                    .pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            // Chart
            CardView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        SectionHeader(title: "Last 14 days", systemImage: "chart.xyaxis.line")
                        Spacer()
                        Text("\(todayCount) today").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    }
                    LineChartView(values: series.map { Double($0.count) },
                                  labels: series.enumerated().map { $0.offset % 2 == 0 ? Formatters.dayMonth($0.element.date) : "" },
                                  tint: Theme.accent,
                                  baseline: Double(store.expectedDailyEggs(for: scope)))
                    HStack(spacing: 16) {
                        legendDot(Theme.accent, "Collected")
                        legendDot(Theme.laying, "Expected (\(store.expectedDailyEggs(for: scope))/day)")
                        Spacer()
                    }
                }
            }

            ActionButton(title: "Add Eggs", systemImage: "plus", kind: .boost) {
                editingEntry = nil; showAdd = true
            }

            // Entries
            SectionHeader(title: "Recent entries", systemImage: "list.bullet")
            if entries.isEmpty {
                CardView { EmptyStateView(systemImage: "oval.portrait", title: "No entries",
                                          message: "Add a daily egg count to chart the dip.") }
            }
            ForEach(entries.prefix(30)) { e in
                entryRow(e)
            }
        }
        .sheet(isPresented: $showAdd) {
            EggEntrySheet(entry: editingEntry, defaultBirdID: scope ?? store.birds.first?.id)
                .environmentObject(store)
        }
    }

    private var todayCount: Int {
        series.last?.count ?? 0
    }

    private func legendDot(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(c).frame(width: 9, height: 9)
            Text(t).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
    }

    private func entryRow(_ e: EggEntry) -> some View {
        CardView {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Theme.accent.opacity(0.15)).frame(width: 40, height: 40)
                    Text("\(e.count)").font(Theme.heading(16)).foregroundColor(Theme.accent)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(store.birdName(e.birdID)).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                    Text(Formatters.date(e.date)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Button(action: { editingEntry = e; showAdd = true }) {
                    Image(systemName: "pencil").foregroundColor(Theme.primary)
                }.buttonStyle(PlainButtonStyle())
                Button(action: { withAnimation { store.deleteEgg(e) } }) {
                    Image(systemName: "trash").foregroundColor(Theme.textInactive)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// MARK: - Egg entry sheet

struct EggEntrySheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode

    @State private var birdID: UUID
    @State private var date: Date
    @State private var count: Int
    private let isNew: Bool

    init(entry: EggEntry?, defaultBirdID: UUID?) {
        self.isNew = (entry == nil)
        _birdID = State(initialValue: entry?.birdID ?? defaultBirdID ?? UUID())
        _date = State(initialValue: entry?.date ?? Date())
        _count = State(initialValue: entry?.count ?? 0)
        self.existingID = entry?.id
    }
    private let existingID: UUID?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    CardView {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("BIRD / GROUP").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            Picker("", selection: $birdID) {
                                ForEach(store.birds) { b in Text(b.name).tag(b.id) }
                            }.pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    CardView {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("DATE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            DatePicker("", selection: $date, displayedComponents: .date)
                                .labelsHidden().accentColor(Theme.accent)
                        }
                    }
                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Eggs collected", systemImage: "oval.portrait.fill")
                            HStack {
                                Stepper(value: $count, in: 0...500) {
                                    Text("\(count) egg\(count == 1 ? "" : "s")").font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
                                }
                            }
                        }
                    }
                    ActionButton(title: isNew ? "Add Entry" : "Save Entry", systemImage: "checkmark", kind: .boost) { save() }
                }
                .padding(Theme.Space.m)
            }
            .featherScreen(showFeathers: false)
            .navigationBarTitle(isNew ? "Add Eggs" : "Edit Entry", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard store.bird(birdID) != nil else { return }
        var e = EggEntry(birdID: birdID, date: date, count: count)
        if let id = existingID { e.id = id }
        store.saveEgg(e)
        presentationMode.wrappedValue.dismiss()
    }
}
