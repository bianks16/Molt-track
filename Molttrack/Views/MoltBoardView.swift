//
//  MoltBoardView.swift  (Screen 01 — Molt Board, + Screen 02 — Add Bird/Group)
//  Molttrack
//
//  The flock board: each bird/group with its molt-stage scale, lay status and a
//  return-to-lay forecast chip. Actions: Add Bird, Log Stage, Forecast.
//  iOS 14 safe.
//

import SwiftUI

// MARK: - Bird card

struct BirdCard: View {
    @EnvironmentObject var store: AppStore
    let bird: Bird

    private var forecast: MoltForecast { store.forecast(for: bird) }

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(Color(hex: bird.colorHex).opacity(0.18)).frame(width: 40, height: 40)
                        Image(systemName: bird.isGroup ? "square.stack.3d.up.fill" : "bird.fill")
                            .foregroundColor(Color(hex: bird.colorHex))
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(bird.name).font(Theme.heading(16)).foregroundColor(Theme.textPrimary).lineLimit(1)
                        Text(bird.isGroup ? "\(bird.headcount) birds · \(bird.breed.displayName)" : bird.breed.displayName)
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary).lineLimit(1)
                    }
                    Spacer()
                    TagChip(text: bird.layStatus.displayName, color: bird.layStatus.color,
                            filled: true, systemImage: bird.layStatus.icon)
                }

                MoltStageScale(stage: bird.currentStage)

                HStack(spacing: 8) {
                    Image(systemName: bird.currentStage.icon).font(.system(size: 12, weight: .bold))
                        .foregroundColor(bird.currentStage.color)
                    Text(bird.currentStage.displayName).font(Theme.caption()).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Image(systemName: "calendar.badge.clock").font(.system(size: 11)).foregroundColor(Theme.accent)
                    Text(forecastChip).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }

    private var forecastChip: String {
        switch bird.currentStage {
        case .none: return "Laying"
        case .complete: return "Back in lay"
        default: return "Returns \(Formatters.dayMonth(forecast.expectedReturnDate))"
        }
    }
}

// MARK: - Molt board

struct MoltBoardView: View {
    @EnvironmentObject var store: AppStore
    @State private var editingBird: Bird? = nil
    @State private var showEditor = false
    @State private var showStageLog = false
    @State private var isEditing = false

    var body: some View {
        ScreenScaffold("Molt Board", subtitle: "Molt season, no panic.") {
            // Actions
            HStack(spacing: 10) {
                ActionButton(title: "Add Bird", systemImage: "plus") {
                    editingBird = nil; showEditor = true
                }
                ActionButton(title: "Log Stage", systemImage: "wind", kind: .boost) {
                    showStageLog = true
                }
                .disabled(store.birds.isEmpty)
                .opacity(store.birds.isEmpty ? 0.5 : 1)
            }
            HStack(spacing: 10) {
                NavigationLink(destination: ForecastView()) {
                    ActionLabel(title: "Forecast", systemImage: "calendar.badge.clock", kind: .secondary)
                }
                .buttonStyle(PlainButtonStyle())
                ActionButton(title: isEditing ? "Done" : "Edit",
                             systemImage: isEditing ? "checkmark" : "slider.horizontal.3",
                             kind: .secondary) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { isEditing.toggle() }
                }
            }

            // Summary strip
            HStack(spacing: 10) {
                StatTile(value: "\(store.moltingEntityCount)", label: "in molt", systemImage: "wind", tint: Theme.molting)
                StatTile(value: Formatters.percent(store.percentLaying), label: "laying", systemImage: "checkmark.circle.fill", tint: Theme.laying)
            }

            if store.birds.isEmpty {
                CardView { EmptyStateView(systemImage: "bird", title: "No birds yet",
                                          message: "Tap Add Bird to track your first hen or flock.") }
            }

            ForEach(store.birds) { bird in
                if isEditing {
                    HStack(spacing: 10) {
                        BirdCard(bird: bird)
                        VStack(spacing: 10) {
                            Button(action: { editingBird = bird; showEditor = true }) {
                                Image(systemName: "pencil").foregroundColor(.white)
                                    .frame(width: 40, height: 40).background(Circle().fill(Theme.primary))
                            }
                            Button(action: { withAnimation { store.deleteBird(bird) } }) {
                                Image(systemName: "trash").foregroundColor(.white)
                                    .frame(width: 40, height: 40).background(Circle().fill(Theme.danger))
                            }
                        }
                    }
                } else {
                    NavigationLink(destination: BirdDetailView(birdID: bird.id)) { BirdCard(bird: bird) }
                        .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            BirdEditorSheet(bird: editingBird).environmentObject(store)
        }
        .sheet(isPresented: $showStageLog) {
            if let first = store.birds.first {
                StageLogView(initialBird: first).environmentObject(store)
            }
        }
    }
}

// MARK: - Bird / group editor (Screen 02)

struct BirdEditorSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    @State private var draft: Bird
    @State private var didApplyDefaults = false
    private let isNew: Bool

    private let palette: [UInt] = [0x64748B, 0x475569, 0xB45309, 0xF59E0B, 0x22C55E,
                                   0xEF4444, 0x6366F1, 0x0EA5E9, 0xEC4899, 0x14B8A6]

    init(bird: Bird?) {
        self.isNew = (bird == nil)
        _draft = State(initialValue: bird ?? Bird(name: "", isGroup: false, count: 1))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    LabeledField(label: draft.isGroup ? "Group name" : "Bird name / ring ID",
                                 text: $draft.name,
                                 placeholder: draft.isGroup ? "e.g. Back Run Flock" : "e.g. Henrietta / R12")

                    pickerCard("Track as") {
                        Picker("", selection: $draft.isGroup) {
                            Text("Single bird").tag(false)
                            Text("Group").tag(true)
                        }.pickerStyle(SegmentedPickerStyle())
                    }

                    if draft.isGroup {
                        LabeledIntField(label: "Birds in group", value: $draft.count, suffix: "birds")
                    }

                    pickerCard("Breed") {
                        Picker("", selection: $draft.breed) {
                            ForEach(Breed.allCases) { Text($0.displayName).tag($0) }
                        }.pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                    }

                    pickerCard("Age class") {
                        Picker("", selection: $draft.ageClass) {
                            ForEach(AgeClass.allCases) { Text($0.displayName).tag($0) }
                        }.pickerStyle(SegmentedPickerStyle())
                    }

                    CardView {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(draft.breed.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            Text(draft.ageClass.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("ACCENT COLOR").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        HStack(spacing: 10) {
                            ForEach(palette, id: \.self) { hex in
                                Circle().fill(Color(hex: hex)).frame(width: 30, height: 30)
                                    .overlay(Circle().stroke(Theme.textPrimary, lineWidth: draft.colorHex == hex ? 3 : 0))
                                    .onTapGesture { draft.colorHex = hex }
                            }
                        }
                    }

                    LabeledField(label: "Notes", text: $draft.notes, placeholder: "Optional notes")

                    ActionButton(title: isNew ? "Add Bird" : "Save Changes", systemImage: "checkmark") { save() }
                        .padding(.top, 6)
                        .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .opacity(draft.name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                }
                .padding(Theme.Space.m)
            }
            .featherScreen(showFeathers: false)
            .navigationBarTitle(isNew ? "New Bird" : "Edit Bird", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard isNew, !didApplyDefaults else { return }
            didApplyDefaults = true
            draft.breed = store.settings.defaultBreed
            draft.isGroup = (store.settings.trackLevel == .perGroup)
            draft.count = draft.isGroup ? 6 : 1
            draft.colorHex = draft.isGroup ? 0x64748B : 0xB45309
        }
    }

    private func pickerCard<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            content()
        }
    }

    private func save() {
        var b = draft
        b.name = b.name.trimmingCharacters(in: .whitespaces)
        guard !b.name.isEmpty else { return }
        if !b.isGroup { b.count = 1 }
        store.updateBird(b)
        presentationMode.wrappedValue.dismiss()
    }
}
