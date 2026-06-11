//
//  Charts.swift
//  Molttrack
//
//  Hand-drawn charts (Swift Charts is iOS 16+). Line (egg dip / feather
//  recovery), bar, grouped bar (season compare) and donut (flock split), all
//  built with Shape/Path/GeometryReader. iOS 14 safe.
//

import SwiftUI

struct ChartDatum: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    var color: Color = Theme.primary
}

// MARK: - Line chart (with optional baseline)

struct LineChartView: View {
    let values: [Double]
    var labels: [String] = []
    var tint: Color = Theme.primary
    var baseline: Double? = nil
    var height: CGFloat = 150

    private var maxValue: Double { max(values.max() ?? 1, baseline ?? 1, 1) }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let step = values.count > 1 ? w / CGFloat(values.count - 1) : w
                ZStack {
                    // grid
                    Path { p in
                        for i in 0...4 {
                            let y = h * CGFloat(i) / 4
                            p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y))
                        }
                    }
                    .stroke(Theme.stroke.opacity(0.6), lineWidth: 0.5)

                    // baseline (expected) dashed line
                    if let base = baseline, maxValue > 0 {
                        let by = h - CGFloat(base / maxValue) * h
                        Path { p in p.move(to: CGPoint(x: 0, y: by)); p.addLine(to: CGPoint(x: w, y: by)) }
                            .stroke(Theme.laying.opacity(0.8), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                    }

                    // area fill
                    Path { p in
                        guard !values.isEmpty else { return }
                        p.move(to: CGPoint(x: 0, y: h))
                        for (i, v) in values.enumerated() {
                            p.addLine(to: CGPoint(x: CGFloat(i) * step, y: h - CGFloat(v / maxValue) * h))
                        }
                        p.addLine(to: CGPoint(x: CGFloat(values.count - 1) * step, y: h))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [tint.opacity(0.28), tint.opacity(0.02)],
                                         startPoint: .top, endPoint: .bottom))

                    // line
                    Path { p in
                        guard !values.isEmpty else { return }
                        p.move(to: CGPoint(x: 0, y: h - CGFloat(values[0] / maxValue) * h))
                        for (i, v) in values.enumerated() {
                            p.addLine(to: CGPoint(x: CGFloat(i) * step, y: h - CGFloat(v / maxValue) * h))
                        }
                    }
                    .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    // points
                    ForEach(Array(values.enumerated()), id: \.offset) { i, v in
                        Circle().fill(tint).frame(width: 6, height: 6)
                            .position(x: CGFloat(i) * step, y: h - CGFloat(v / maxValue) * h)
                    }
                }
            }
            .frame(height: height)

            if !labels.isEmpty {
                HStack(spacing: 0) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { _, l in
                        Text(l).font(Theme.caption(9)).foregroundColor(Theme.textSecondary)
                            .frame(maxWidth: .infinity).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }
            }
        }
    }
}

// MARK: - Bar chart (vertical)

struct BarChartView: View {
    let data: [ChartDatum]
    var height: CGFloat = 150

    private var maxValue: Double { max(data.map { $0.value }.max() ?? 1, 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(data) { d in
                VStack(spacing: 6) {
                    Text(Formatters.decimal(d.value, digits: 0))
                        .font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(colors: [d.color, d.color.opacity(0.55)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: max(CGFloat(d.value / maxValue) * height, 3))
                    Text(d.label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: height + 36)
    }
}

// MARK: - Grouped bars (season vs season)

struct GroupedBarChartView: View {
    struct Group: Identifiable { let id = UUID(); let label: String; let a: Double; let b: Double }
    let groups: [Group]
    var aColor: Color = Theme.primary
    var bColor: Color = Theme.accent
    var height: CGFloat = 150

    private var maxValue: Double { max(groups.flatMap { [$0.a, $0.b] }.max() ?? 1, 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 14) {
            ForEach(groups) { g in
                VStack(spacing: 6) {
                    HStack(alignment: .bottom, spacing: 4) {
                        bar(g.a, aColor)
                        bar(g.b, bColor)
                    }
                    Text(g.label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: height + 22)
    }

    private func bar(_ v: Double, _ c: Color) -> some View {
        RoundedRectangle(cornerRadius: 4).fill(c)
            .frame(width: 16, height: max(CGFloat(v / maxValue) * height, 3))
    }
}

// MARK: - Donut chart

struct DonutChartView: View {
    let data: [ChartDatum]
    var size: CGFloat = 150
    var lineWidth: CGFloat = 24
    var centerTitle: String = ""
    var centerSubtitle: String = "total"

    private var total: Double { max(data.reduce(0) { $0 + $1.value }, 0.0001) }

    var body: some View {
        ZStack {
            if data.allSatisfy({ $0.value == 0 }) {
                Circle().stroke(Theme.stroke, lineWidth: lineWidth)
            } else {
                ForEach(Array(segments().enumerated()), id: \.offset) { _, seg in
                    Circle()
                        .trim(from: seg.start, to: seg.end)
                        .stroke(seg.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                        .rotationEffect(.degrees(-90))
                }
            }
            VStack(spacing: 0) {
                Text(centerTitle.isEmpty ? Formatters.decimal(total, digits: 0) : centerTitle)
                    .font(Theme.title(20)).foregroundColor(Theme.textPrimary)
                Text(centerSubtitle).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
            }
        }
        .frame(width: size, height: size)
    }

    private func segments() -> [(start: CGFloat, end: CGFloat, color: Color)] {
        var result: [(CGFloat, CGFloat, Color)] = []
        var running: Double = 0
        for d in data {
            let start = running / total
            running += d.value
            let end = running / total
            result.append((CGFloat(start), CGFloat(end), d.color))
        }
        return result
    }
}

// MARK: - Legend

struct ChartLegend: View {
    let items: [ChartDatum]
    var unit: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(items) { item in
                HStack(spacing: 8) {
                    Circle().fill(item.color).frame(width: 9, height: 9)
                    Text(item.label).font(Theme.caption()).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Text(Formatters.decimal(item.value, digits: 0) + unit)
                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
        }
    }
}
