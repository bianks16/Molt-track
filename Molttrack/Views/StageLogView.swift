//
//  StageLogView.swift  (Screen 03 — Stage Log)
//  Molttrack
//
//  Log a molt stage for a bird/group: pick the stage on the scale, set a date,
//  note, feather score and an optional photo. Saving updates the bird's current
//  stage, lay status, molt-start date and season. iOS 14 safe.
//

import SwiftUI

struct StageLogView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode

    @State private var selectedBirdID: UUID
    @State private var stage: MoltStage
    @State private var date: Date = Date()
    @State private var note: String = ""
    @State private var featherScore: Int
    @State private var pickedImage: UIImage? = nil
    @State private var showCamera = false
    @State private var showLibrary = false

    init(initialBird: Bird) {
        _selectedBirdID = State(initialValue: initialBird.id)
        _stage = State(initialValue: initialBird.currentStage == .none ? .onset : initialBird.currentStage)
        _featherScore = State(initialValue: initialBird.featherScore)
    }

    private var bird: Bird? { store.bird(selectedBirdID) }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {

                    // Bird selector
                    CardView {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("BIRD / GROUP").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            Picker("", selection: $selectedBirdID) {
                                ForEach(store.birds) { b in Text(b.name).tag(b.id) }
                            }
                            .pickerStyle(MenuPickerStyle()).accentColor(Theme.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    // Stage scale
                    CardView {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Molt stage", systemImage: "wind")
                            MoltStagePicker(selection: $stage)
                            HStack(spacing: 8) {
                                Image(systemName: stage.icon).foregroundColor(stage.color)
                                Text(stage.blurb).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            }
                        }
                    }

                    // Date
                    CardView {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("DATE OBSERVED").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            DatePicker("", selection: $date, displayedComponents: .date)
                                .labelsHidden().accentColor(Theme.accent)
                        }
                    }

                    // Feather score
                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Feather score", subtitle: "1 = rough · 5 = full plumage",
                                          systemImage: "star.leadinghalf.filled")
                            FeatherScorePicker(score: $featherScore)
                        }
                    }

                    // Photo
                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Photo", subtitle: "Optional", systemImage: "camera.fill")
                            if let img = pickedImage {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(height: 180).frame(maxWidth: .infinity).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
                            }
                            HStack(spacing: 10) {
                                ActionButton(title: "Camera", systemImage: "camera", kind: .secondary) { showCamera = true }
                                ActionButton(title: "Library", systemImage: "photo", kind: .secondary) { showLibrary = true }
                            }
                            if pickedImage != nil {
                                Button(action: { pickedImage = nil }) {
                                    Text("Remove photo").font(Theme.caption()).foregroundColor(Theme.danger)
                                }
                            }
                        }
                    }

                    LabeledField(label: "Note", text: $note, placeholder: "What did you see?")

                    ActionButton(title: "Save Stage Log", systemImage: "checkmark", kind: .boost) { save() }
                        .padding(.top, 4)
                }
                .padding(Theme.Space.m)
            }
            .featherScreen(showFeathers: false)
            .navigationBarTitle("Log Stage", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showCamera) { CameraPicker { pickedImage = $0 } }
        .sheet(isPresented: $showLibrary) { PhotoLibraryPicker { pickedImage = $0 } }
    }

    private func save() {
        guard let bird = bird else { return }
        let fileName = pickedImage.flatMap { PhotoStore.shared.save($0) }
        store.logStage(for: bird, stage: stage, date: date, note: note,
                       photoFileName: fileName, featherScore: featherScore)
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Feather score picker (1…5)

struct FeatherScorePicker: View {
    @Binding var score: Int
    var body: some View {
        HStack(spacing: 10) {
            ForEach(1...5, id: \.self) { i in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { score = i }
                }) {
                    ZStack {
                        Circle()
                            .fill(i <= score ? Theme.primary : Theme.surfaceAlt)
                            .frame(width: 44, height: 44)
                            .overlay(Circle().stroke(Theme.stroke, lineWidth: i <= score ? 0 : 1))
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(i <= score ? .white : Theme.textInactive)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            Spacer()
            Text("\(score)/5").font(Theme.heading(16)).foregroundColor(Theme.primary)
        }
    }
}
