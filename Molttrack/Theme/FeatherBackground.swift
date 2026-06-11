//
//  FeatherBackground.swift
//  Molttrack
//
//  The reusable soft "feathery" backdrop: gradient + faint dot texture + a
//  couple of large translucent feathers. Plus the FeatherShape used across the
//  splash, stage scale and decorations. Drawn entirely with Shapes/Paths
//  (no assets). iOS 14 safe.
//

import SwiftUI

// MARK: - Feather shape (a single vane with central rachis)

struct FeatherShape: Shape {
    /// Draws a feather pointing up (tip at top, quill at bottom) inside `rect`.
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let midX = rect.midX
        let tip = CGPoint(x: midX, y: rect.minY)
        let base = CGPoint(x: midX, y: rect.maxY)

        // Right vane edge: tip -> widest -> base, curved
        p.move(to: tip)
        p.addQuadCurve(to: CGPoint(x: midX + w * 0.42, y: rect.minY + h * 0.55),
                       control: CGPoint(x: midX + w * 0.30, y: rect.minY + h * 0.18))
        p.addQuadCurve(to: base,
                       control: CGPoint(x: midX + w * 0.30, y: rect.minY + h * 0.92))
        // Left vane edge: base -> widest -> tip, curved
        p.addQuadCurve(to: CGPoint(x: midX - w * 0.42, y: rect.minY + h * 0.55),
                       control: CGPoint(x: midX - w * 0.30, y: rect.minY + h * 0.92))
        p.addQuadCurve(to: tip,
                       control: CGPoint(x: midX - w * 0.30, y: rect.minY + h * 0.18))
        p.closeSubpath()
        return p
    }
}

/// The central rachis + a few barb lines, for a more detailed feather look.
struct FeatherDetail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let midX = rect.midX
        // rachis
        p.move(to: CGPoint(x: midX, y: rect.minY + h * 0.04))
        p.addLine(to: CGPoint(x: midX, y: rect.maxY))
        // barbs
        let count = 6
        for i in 1...count {
            let t = CGFloat(i) / CGFloat(count + 1)
            let y = rect.minY + h * (0.10 + t * 0.78)
            let spread = w * 0.30 * (1 - t * 0.4)
            p.move(to: CGPoint(x: midX, y: y))
            p.addLine(to: CGPoint(x: midX + spread, y: y - h * 0.06))
            p.move(to: CGPoint(x: midX, y: y))
            p.addLine(to: CGPoint(x: midX - spread, y: y - h * 0.06))
        }
        return p
    }
}

// MARK: - A composed feather glyph (fill + detail) reused in splash / scale

struct FeatherGlyph: View {
    var fill: Color = Theme.primary
    var detail: Color = Theme.surface
    var body: some View {
        ZStack {
            FeatherShape().fill(fill)
            FeatherDetail().stroke(detail.opacity(0.7),
                                   style: StrokeStyle(lineWidth: 1, lineCap: .round))
        }
    }
}

// MARK: - Backdrop view

struct FeatherBackground: View {
    var showFeathers: Bool = true

    var body: some View {
        ZStack {
            Theme.background

            // faint dotted "down" texture
            DotTexture(spacing: 30)
                .fill(Theme.primary.opacity(0.05))

            if showFeathers {
                // large translucent feathers floating in corners
                FeatherShape()
                    .fill(Theme.featherGlow)
                    .frame(width: 150, height: 230)
                    .rotationEffect(.degrees(28))
                    .position(x: UIScreen.main.bounds.width - 50, y: 120)

                FeatherShape()
                    .fill(Theme.warmGlow)
                    .frame(width: 110, height: 170)
                    .rotationEffect(.degrees(-36))
                    .position(x: 30, y: UIScreen.main.bounds.height - 160)
            }
        }
        .ignoresSafeArea()
    }
}

/// A scatter of tiny dots (soft "down" texture) drawn as a Shape.
struct DotTexture: Shape {
    var spacing: CGFloat = 30
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r: CGFloat = 1.2
        var y: CGFloat = spacing / 2
        var row = 0
        while y < rect.height {
            let offset: CGFloat = (row % 2 == 0) ? 0 : spacing / 2
            var x: CGFloat = spacing / 2 + offset
            while x < rect.width {
                p.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                x += spacing
            }
            y += spacing
            row += 1
        }
        return p
    }
}

/// Convenience modifier so any screen can sit on the feather backdrop.
extension View {
    func featherScreen(showFeathers: Bool = true) -> some View {
        ZStack {
            FeatherBackground(showFeathers: showFeathers)
            self
        }
    }
}
