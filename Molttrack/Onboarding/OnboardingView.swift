//
//  OnboardingView.swift
//  Molttrack
//
//  Four interactive onboarding screens, first launch only. Each has a unique
//  gesture: (1) tap-to-burst feathers, (2) drag-to-pick breed, (3) scroll-driven
//  parallax, (4) date + stepper. Choices persist into AppStore settings.
//  iOS 14 safe (PageTabViewStyle, presentationMode, withAnimation).
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    let onComplete: () -> Void

    @State private var page = 0
    @State private var trackLevel: TrackLevel = .perBird
    @State private var breed: Breed = .mixed
    @State private var ageClass: AgeClass = .annual
    @State private var seasonStart: Date = Date()

    var body: some View {
        ZStack {
            FeatherBackground(showFeathers: true)

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Theme.caption(14))
                        .foregroundColor(Theme.textSecondary)
                        .padding(.horizontal, Theme.Space.m)
                        .padding(.top, Theme.Space.m)
                }

                TabView(selection: $page) {
                    TrackLevelPage(trackLevel: $trackLevel).tag(0)
                    BreedPage(breed: $breed).tag(1)
                    AgePage(ageClass: $ageClass).tag(2)
                    SeasonPage(seasonStart: $seasonStart, breed: breed, ageClass: ageClass).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(i == page ? Theme.accent : Theme.stroke)
                            .frame(width: i == page ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7))
                    }
                }
                .padding(.vertical, 12)

                ActionButton(title: primaryTitle,
                             systemImage: page == 3 ? "checkmark.circle.fill" : "arrow.right") {
                    advance()
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Level"
        case 1: return "Set Breed"
        case 2: return "Set Age"
        default: return "Start Tracking"
        }
    }

    private func advance() {
        if page < 3 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        var s = store.settings
        s.trackLevel = trackLevel
        s.defaultBreed = breed
        s.seasonStartDate = seasonStart
        store.updateSettings(s)
        onComplete()
    }
}

// MARK: - Page 1: Track level (tap-to-burst feathers)

private struct TrackLevelPage: View {
    @Binding var trackLevel: TrackLevel
    @State private var bursts: [Burst] = []
    @State private var pulse = false

    struct Burst: Identifiable { let id = UUID(); let angle: Double; var go = false }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            header("Track per bird or per group?",
                   "Tap the emblem — this sets how granular your records are.")

            ZStack {
                ForEach(bursts) { b in
                    FeatherShape()
                        .fill(Theme.accent)
                        .frame(width: 10, height: 16)
                        .rotationEffect(.degrees(b.angle * 57))
                        .offset(x: b.go ? CGFloat(cos(b.angle)) * 95 : 0,
                                y: b.go ? CGFloat(sin(b.angle)) * 95 : 0)
                        .opacity(b.go ? 0 : 1)
                }
                Circle()
                    .fill(Theme.primaryGradient)
                    .frame(width: 116, height: 116)
                    .scaleEffect(pulse ? 1.05 : 0.97)
                    .overlay(Image(systemName: trackLevel.icon)
                        .font(.system(size: 46, weight: .bold))
                        .foregroundColor(.white))
                    .shadow(color: Theme.featherGlow, radius: 16, y: 6)
            }
            .frame(height: 130)
            .onTapGesture { burst() }

            VStack(spacing: 10) {
                ForEach(TrackLevel.allCases) { level in
                    optionRow(level)
                }
            }
            .padding(.horizontal, Theme.Space.l)
            Spacer()
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true } }
        .onDisappear { pulse = false }
    }

    private func optionRow(_ level: TrackLevel) -> some View {
        Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { trackLevel = level }
            burst()
        }) {
            HStack {
                Image(systemName: level.icon).foregroundColor(trackLevel == level ? .white : Theme.primary)
                    .frame(width: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(level.displayName).font(Theme.heading(15))
                        .foregroundColor(trackLevel == level ? .white : Theme.textPrimary)
                    Text(level.subtitle).font(Theme.caption(11))
                        .foregroundColor(trackLevel == level ? .white.opacity(0.85) : Theme.textSecondary)
                }
                Spacer()
                if trackLevel == level { Image(systemName: "checkmark.circle.fill").foregroundColor(.white) }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m)
                .fill(trackLevel == level ? Theme.primary : Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                .stroke(Theme.stroke, lineWidth: trackLevel == level ? 0 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func burst() {
        bursts = (0..<10).map { Burst(angle: Double($0) / 10 * 2 * .pi) }
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.7)) {
                for i in bursts.indices { bursts[i].go = true }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { bursts.removeAll() }
    }
}

// MARK: - Page 2: Breed (drag selector)

private struct BreedPage: View {
    @Binding var breed: Breed
    private let breeds = Breed.allCases

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            header("Which breed(s)?",
                   "Drag the marker — breed sets typical molt length & recovery.")

            // Drag track
            GeometryReader { geo in
                let inset: CGFloat = 18
                let trackWidth = geo.size.width - inset * 2
                let index = breeds.firstIndex(of: breed) ?? 0
                let knobX = inset + trackWidth * CGFloat(index) / CGFloat(breeds.count - 1)

                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surfaceAlt).frame(height: 10)
                        .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))
                        .padding(.horizontal, inset)
                    Capsule().fill(Theme.primaryGradient)
                        .frame(width: max(knobX - inset, 0) + inset, height: 10)
                        .padding(.leading, 0)

                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 34, height: 34)
                        .overlay(Image(systemName: "hand.draw.fill").foregroundColor(.white).font(.system(size: 13, weight: .bold)))
                        .shadow(color: Theme.warmGlow, radius: 6, y: 3)
                        .position(x: knobX, y: 18)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { v in
                                    let clamped = min(max(v.location.x - inset, 0), trackWidth)
                                    let idx = Int((clamped / trackWidth * CGFloat(breeds.count - 1)).rounded())
                                    let newBreed = breeds[min(max(idx, 0), breeds.count - 1)]
                                    if newBreed != breed {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { breed = newBreed }
                                    }
                                }
                        )
                }
                .frame(height: 36)
                .position(x: geo.size.width / 2, y: 26)
            }
            .frame(height: 52)
            .padding(.horizontal, Theme.Space.l)

            CardView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "bird.fill").foregroundColor(Theme.primary)
                        Text(breed.displayName).font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        TagChip(text: breed.recovery.displayName + " recovery", color: breed.recovery.color)
                    }
                    HStack(spacing: 16) {
                        miniStat("\(breed.baseMoltWeeks)w", "typical molt")
                        miniStat("\(breed.recovery.basePauseDays)d", "base pause")
                    }
                    Text(breed.note).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
            .padding(.horizontal, Theme.Space.l)
            Spacer()
        }
    }

    private func miniStat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(v).font(Theme.heading(16)).foregroundColor(Theme.accent)
            Text(l).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
    }
}

// MARK: - Page 3: Age (scroll-driven parallax)

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

private struct AgePage: View {
    @Binding var ageClass: AgeClass
    @State private var offset: CGFloat = 0

    var body: some View {
        ScrollView {
            ZStack(alignment: .top) {
                // parallax layers
                FeatherShape()
                    .fill(Theme.featherGlow)
                    .frame(width: 120, height: 180)
                    .rotationEffect(.degrees(20))
                    .offset(x: 96, y: -offset * 0.5 + 10)
                Image(systemName: ageClass.icon)
                    .font(.system(size: 120, weight: .thin))
                    .foregroundColor(Theme.primary.opacity(0.10))
                    .offset(x: -100, y: -offset * 0.3 + 50)

                VStack(spacing: Theme.Space.l) {
                    GeometryReader { proxy in
                        Color.clear.preference(key: ScrollOffsetKey.self,
                                               value: proxy.frame(in: .named("ageScroll")).minY)
                    }
                    .frame(height: 0)

                    VStack(spacing: 6) {
                        Text("How old is the flock?")
                            .font(Theme.title(26)).multilineTextAlignment(.center)
                            .foregroundColor(Theme.textPrimary)
                            .offset(y: offset * 0.12)
                        Text("Age decides first molt vs. the yearly autumn molt. Scroll to explore.")
                            .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, Theme.Space.xl)
                    .padding(.horizontal, Theme.Space.l)

                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            Picker("", selection: $ageClass) {
                                ForEach(AgeClass.allCases) { Text($0.displayName).tag($0) }
                            }.pickerStyle(SegmentedPickerStyle())

                            HStack(spacing: 8) {
                                Image(systemName: ageClass.icon).foregroundColor(Theme.primary)
                                Text(ageClass.subtitle).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            }
                            Text(ageClass.note).font(Theme.body()).foregroundColor(Theme.textSecondary)
                        }
                    }
                    .padding(.horizontal, Theme.Space.l)

                    ForEach(AgeClass.allCases) { age in
                        infoRow(age)
                    }
                    .padding(.horizontal, Theme.Space.l)

                    Spacer(minLength: 60)
                }
            }
        }
        .coordinateSpace(name: "ageScroll")
        .onPreferenceChange(ScrollOffsetKey.self) { offset = $0 }
    }

    private func infoRow(_ age: AgeClass) -> some View {
        HStack(spacing: 12) {
            Image(systemName: age.icon).foregroundColor(age == ageClass ? Theme.accent : Theme.textSecondary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(age.displayName).font(Theme.caption(13)).foregroundColor(Theme.textPrimary)
                Text(age.subtitle).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
            }
            Spacer()
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s)
            .fill(age == ageClass ? Theme.surfaceAlt : Color.clear))
    }
}

// MARK: - Page 4: Season start (date + stepper)

private struct SeasonPage: View {
    @Binding var seasonStart: Date
    let breed: Breed
    let ageClass: AgeClass

    private var windowEnd: Date {
        let weeks = max(breed.baseMoltWeeks + ageClass.weeksAdjust, 4)
        return Calendar.current.date(byAdding: .day, value: weeks * 7, to: seasonStart) ?? seasonStart
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            header("When does the season start?",
                   "Set the date — we project the molt window and lay pause.")

            CardView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("SEASON START").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        DatePicker("", selection: $seasonStart, displayedComponents: .date)
                            .labelsHidden()
                            .accentColor(Theme.accent)
                    }

                    // ± shift stepper (the page's distinct gesture)
                    HStack {
                        Text("Shift window").font(Theme.body()).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Button(action: { shift(-7) }) {
                            Image(systemName: "minus").frame(width: 36, height: 36)
                                .background(Circle().fill(Theme.surfaceAlt))
                                .overlay(Circle().stroke(Theme.stroke, lineWidth: 1))
                                .foregroundColor(Theme.primary)
                        }.buttonStyle(PlainButtonStyle())
                        Text("1 wk").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            .frame(width: 44)
                        Button(action: { shift(7) }) {
                            Image(systemName: "plus").frame(width: 36, height: 36)
                                .background(Circle().fill(Theme.surfaceAlt))
                                .overlay(Circle().stroke(Theme.stroke, lineWidth: 1))
                                .foregroundColor(Theme.primary)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(.horizontal, Theme.Space.l)

            CardView {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar.badge.clock").foregroundColor(Theme.accent)
                        Text("Expected molt window").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    }
                    Text("\(Formatters.date(seasonStart)) → \(Formatters.date(windowEnd))")
                        .font(Theme.body()).foregroundColor(Theme.textSecondary)
                    Text("Based on a \(breed.displayName) (\(ageClass.displayName.lowercased())) molt.")
                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
            .padding(.horizontal, Theme.Space.l)
            Spacer()
        }
    }

    private func shift(_ days: Int) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            seasonStart = Calendar.current.date(byAdding: .day, value: days, to: seasonStart) ?? seasonStart
        }
    }
}

// MARK: - Shared header

private func header(_ title: String, _ subtitle: String) -> some View {
    VStack(spacing: 6) {
        Text(title)
            .font(Theme.title(27)).multilineTextAlignment(.center)
            .foregroundColor(Theme.textPrimary)
        Text(subtitle)
            .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
            .multilineTextAlignment(.center)
    }
    .padding(.horizontal, Theme.Space.l)
    .padding(.top, Theme.Space.l)
}
