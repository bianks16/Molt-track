//
//  ReportsView.swift  (Screen 11 — Reports)
//  Molttrack
//
//  Compose a molt report (stages, pauses, recovery, lay %) and export a real
//  PDF via UIGraphicsPDFRenderer + share sheet. iOS 14 safe (NSAttributedString
//  drawing, no Swift AttributedString).
//

import SwiftUI
import UIKit

enum ReportSection: String, CaseIterable, Identifiable {
    case overview, birds, forecasts, eggs, feather, seasons
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: return "Flock Overview"
        case .birds: return "Birds & Stages"
        case .forecasts: return "Lay Pause Forecasts"
        case .eggs: return "Egg Production"
        case .feather: return "Feather Scores"
        case .seasons: return "Seasons"
        }
    }
    var icon: String {
        switch self {
        case .overview: return "chart.bar.fill"
        case .birds: return "bird.fill"
        case .forecasts: return "calendar.badge.clock"
        case .eggs: return "oval.portrait.fill"
        case .feather: return "leaf.fill"
        case .seasons: return "arrow.left.arrow.right"
        }
    }
}

final class ReportViewModel: ObservableObject {
    @Published var selected: Set<ReportSection> = Set(ReportSection.allCases)
    @Published var generated = false

    func toggle(_ s: ReportSection) {
        if selected.contains(s) { selected.remove(s) } else { selected.insert(s) }
    }

    func content(_ store: AppStore) -> [(ReportSection, [String])] {
        ReportSection.allCases.filter { selected.contains($0) }.map { ($0, lines(for: $0, store: store)) }
    }

    private func lines(for section: ReportSection, store: AppStore) -> [String] {
        switch section {
        case .overview:
            return [
                "Total birds: \(store.totalHeadcount)",
                "Laying now: \(store.layingHeadcount) (\(Formatters.percent(store.percentLaying)))",
                "In molt: \(store.moltingHeadcount) across \(store.moltingEntityCount) record(s)",
                "Recommended feed protein: \(store.recommendedProteinPct)%"
            ]
        case .birds:
            return store.birds.map {
                "\($0.name) — \($0.currentStage.displayName), \($0.layStatus.displayName), \($0.breed.displayName), feather \($0.featherScore)/5"
            }
        case .forecasts:
            let molting = store.birds.filter { $0.isMolting }
            if molting.isEmpty { return ["No birds currently molting."] }
            return molting.map {
                let f = store.forecast(for: $0)
                return "\($0.name): \(f.severity.rawValue) molt, ~\(f.pauseWeeks)w pause, returns \(Formatters.date(f.expectedReturnDate))"
            }
        case .eggs:
            let series = store.eggSeries(for: nil, days: 7)
            let total = series.reduce(0) { $0 + $1.count }
            return [
                "Eggs last 7 days: \(total)",
                "Today: \(series.last?.count ?? 0)",
                "Expected/day at full lay: \(store.expectedDailyEggs(for: nil))"
            ]
        case .feather:
            return store.birds.map { "\($0.name): feather score \($0.featherScore)/5" }
        case .seasons:
            if store.seasons.isEmpty { return ["No seasons recorded."] }
            return store.seasons.map {
                "\(store.birdName($0.birdID)) \($0.year): \($0.lengthWeeks)w molt, \(max($0.pauseDays/7,0))w pause\($0.isComplete ? "" : " (ongoing)")"
            }
        }
    }

    func makePDF(_ store: AppStore) -> URL? {
        let pageW: CGFloat = 595, pageH: CGFloat = 842, margin: CGFloat = 40
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("MoltTrack-Report.pdf")

        let titleAttr: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 24), .foregroundColor: UIColor(hex: 0x1E293B)]
        let sectionAttr: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 16), .foregroundColor: UIColor(hex: 0x475569)]
        let bodyAttr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor(hex: 0x222222)]
        let metaAttr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor(hex: 0x888888)]

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()
                func ensure(_ h: CGFloat) { if y + h > pageH - margin { ctx.beginPage(); y = margin } }
                func draw(_ text: String, _ attr: [NSAttributedString.Key: Any], _ height: CGFloat) {
                    ensure(height)
                    (text as NSString).draw(in: CGRect(x: margin, y: y, width: pageW - margin * 2, height: height), withAttributes: attr)
                    y += height
                }

                draw("Molt Track — Flock Report", titleAttr, 34)
                draw("Generated \(Formatters.date(Date()))", metaAttr, 18)
                y += 6
                ctx.cgContext.setStrokeColor(UIColor(hex: 0xCCCCCC).cgColor)
                ctx.cgContext.move(to: CGPoint(x: margin, y: y)); ctx.cgContext.addLine(to: CGPoint(x: pageW - margin, y: y)); ctx.cgContext.strokePath()
                y += 14

                for (section, lines) in content(store) {
                    draw(section.title, sectionAttr, 24)
                    for line in lines { draw("•  " + line, bodyAttr, 18) }
                    y += 10
                }

                draw("Created with Molt Track — offline molt tracking. Molt season, no panic.", metaAttr, 16)
            }
            return url
        } catch { return nil }
    }
}

struct ReportsView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var vm = ReportViewModel()
    @State private var shareURL: ShareURL?
    @State private var exportFailed = false

    struct ShareURL: Identifiable { let id = UUID(); let url: URL }

    var body: some View {
        ScreenScaffold("Reports", subtitle: "Stages, pauses, recovery & lay %") {
            HStack(spacing: 10) {
                ActionButton(title: "Generate", systemImage: "doc.badge.gearshape") {
                    withAnimation { vm.generated = true }
                }
                ActionButton(title: "Export PDF", systemImage: "square.and.arrow.up", kind: .secondary) { exportPDF() }
            }

            CardView {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHeader(title: "Include sections", systemImage: "checklist")
                    ForEach(ReportSection.allCases) { section in
                        Toggle(isOn: Binding(get: { vm.selected.contains(section) },
                                             set: { _ in vm.toggle(section); vm.generated = false })) {
                            Label(section.title, systemImage: section.icon)
                                .font(Theme.body()).foregroundColor(Theme.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Theme.accent))
                    }
                }
            }

            if vm.generated { preview }
        }
        .sheet(item: $shareURL) { item in ShareSheet(items: [item.url]) }
        .alert(isPresented: $exportFailed) {
            Alert(title: Text("Export failed"), message: Text("Couldn't build the PDF. Try again."),
                  dismissButton: .default(Text("OK")))
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Preview", subtitle: "Tap Export PDF to share", systemImage: "doc.text.magnifyingglass")
            ForEach(vm.content(store), id: \.0) { section, lines in
                CardView {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack { Image(systemName: section.icon).foregroundColor(Theme.primary)
                            Text(section.title).font(Theme.heading(15)).foregroundColor(Theme.textPrimary) }
                        ForEach(lines, id: \.self) { line in
                            Text("• " + line).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        }
                        if lines.isEmpty { Text("• (no data)").font(Theme.caption()).foregroundColor(Theme.textSecondary) }
                    }
                }
            }
        }
    }

    private func exportPDF() {
        if let url = vm.makePDF(store) { shareURL = ShareURL(url: url) }
        else { exportFailed = true }
    }
}
