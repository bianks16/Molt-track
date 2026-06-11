//
//  SplashView.swift
//  Molttrack
//
//  Thematic launch animation: a feather slowly falls and is replaced by a new
//  one. Three+ simultaneously animated layers: (1) gradient + drifting glow
//  shimmer + down particles, (2) the main falling/​swaying feather, (3) the
//  logo + title spring entrance, with a designed scatter/scale exit. A single
//  coordinator timer drives the staged sequence; every looping animation is
//  torn down in onDisappear. iOS 14 safe.
//

import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    // Loop teardown
    @State private var isVisible = true

    // Staged reveals
    @State private var showBG = false
    @State private var showFeather = false
    @State private var showLogo = false
    @State private var exiting = false

    // Looping layers
    @State private var fall = false
    @State private var sway = false
    @State private var shimmer = false
    @State private var drift = false

    // Single coordinator timer
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    private struct Particle: Identifiable {
        let id: Int
        let xFrac: CGFloat
        let size: CGFloat
        let duration: Double
        let delay: Double
        let rotation: Double
    }
    private let particles: [Particle] = [
        Particle(id: 0, xFrac: 0.18, size: 16, duration: 3.4, delay: 0.0, rotation: 20),
        Particle(id: 1, xFrac: 0.34, size: 22, duration: 4.2, delay: 0.8, rotation: -16),
        Particle(id: 2, xFrac: 0.52, size: 14, duration: 3.0, delay: 1.6, rotation: 28),
        Particle(id: 3, xFrac: 0.68, size: 19, duration: 4.6, delay: 0.4, rotation: -24),
        Particle(id: 4, xFrac: 0.82, size: 13, duration: 3.8, delay: 1.2, rotation: 14),
        Particle(id: 5, xFrac: 0.92, size: 17, duration: 4.0, delay: 2.0, rotation: -10)
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                // ---- Layer 1: background gradient + texture + shimmer ----
                Theme.background.ignoresSafeArea()

                DotTexture(spacing: 28)
                    .fill(Theme.primary.opacity(showBG ? 0.06 : 0))
                    .ignoresSafeArea()

                LinearGradient(colors: [.clear, Theme.warmGlow, .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(width: 240)
                    .rotationEffect(.degrees(22))
                    .offset(x: shimmer ? w * 0.6 : -w * 0.6, y: shimmer ? h * 0.4 : -h * 0.4)
                    .opacity(showBG ? 1 : 0)
                    .ignoresSafeArea()

                // drifting down particles
                ForEach(particles) { p in
                    FeatherShape()
                        .fill(Theme.featherGlow)
                        .frame(width: p.size, height: p.size * 1.6)
                        .rotationEffect(.degrees(p.rotation + (drift ? 30 : -30)))
                        .position(x: w * p.xFrac, y: drift ? h + 60 : -60)
                        .opacity(showBG ? 0.7 : 0)
                        .animation(isVisible
                                   ? Animation.linear(duration: p.duration).repeatForever(autoreverses: false).delay(p.delay)
                                   : .default)
                }

                // ---- Layer 2: the main falling feather ----
                FeatherGlyph(fill: Theme.primary, detail: Theme.surface)
                    .frame(width: 50, height: 80)
                    .rotationEffect(.degrees(sway ? 16 : -16))
                    .offset(x: sway ? 22 : -18,
                            y: exiting ? -h * 0.5 : (fall ? h * 0.10 : -h * 0.42))
                    .scaleEffect(exiting ? 0.4 : 1)
                    .opacity(showFeather ? (exiting ? 0 : 1) : 0)

                // ---- Layer 3: logo + title ----
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Theme.surface)
                            .frame(width: 104, height: 104)
                            .shadow(color: Theme.featherGlow, radius: 18, y: 6)
                        Circle()
                            .stroke(Theme.accent.opacity(0.5), lineWidth: 2)
                            .frame(width: 104, height: 104)
                        FeatherGlyph(fill: Theme.primary, detail: Theme.surface)
                            .frame(width: 40, height: 64)
                            .rotationEffect(.degrees(-12))
                    }
                    .scaleEffect(showLogo ? (exiting ? 1.55 : 1) : 0.4)
                    .opacity(showLogo ? (exiting ? 0 : 1) : 0)

                    VStack(spacing: 5) {
                        Text("MOLT TRACK")
                            .font(.system(size: 30, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.textPrimary)
                            .tracking(3)
                        Text("Molt season, no panic.")
                            .font(Theme.caption(14))
                            .foregroundColor(Theme.textSecondary)
                    }
                    .opacity(showLogo ? (exiting ? 0 : 1) : 0)
                    .offset(y: showLogo ? 0 : 18)
                }
            }
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: - Animation control

    private func start() {
        isVisible = true

        // looping layers
        withAnimation(.linear(duration: 2.2).repeatForever(autoreverses: false)) { fall = true }
        withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { sway = true }
        withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)) { shimmer = true }
        // particles use their own implicit animations bound to `drift`
        drift = true

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }
        if elapsed >= 0.1 && !showBG {
            withAnimation(.easeOut(duration: 0.6)) { showBG = true }
        }
        if elapsed >= 0.6 && !showFeather {
            withAnimation(.easeIn(duration: 0.4)) { showFeather = true }
        }
        if elapsed >= 1.4 && !showLogo {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { showLogo = true }
        }
        if elapsed >= 2.2 && !exiting {
            withAnimation(.easeIn(duration: 0.55)) { exiting = true }
        }
        if elapsed >= 2.8 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        // reset loop state so no animation leaks into the main app
        fall = false
        sway = false
        shimmer = false
        drift = false
        showBG = false
        showFeather = false
        showLogo = false
        exiting = false
    }
}
