//
//  MoltStageScale.swift
//  Molttrack
//
//  The signature component: the molt-stage scale. A read-only progress scale
//  (`MoltStageScale`) and an interactive selector (`MoltStagePicker`) sharing
//  the same look. iOS 14 safe.
//

import SwiftUI

private let kStages = MoltStage.loggable   // onset … complete (5 nodes)

private func nodeIndex(of stage: MoltStage) -> Int {
    // none maps before the first node (-1 → nothing filled)
    kStages.firstIndex(of: stage) ?? (stage == .none ? -1 : kStages.count - 1)
}

// MARK: - Read-only scale

struct MoltStageScale: View {
    let stage: MoltStage
    var showLabels: Bool = true
    var height: CGFloat = 30

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let inset: CGFloat = height / 2
                let usable = geo.size.width - inset * 2
                let current = nodeIndex(of: stage)
                let fillFrac = current < 0 ? 0 : CGFloat(current) / CGFloat(kStages.count - 1)

                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.stroke).frame(height: 7)
                        .padding(.horizontal, inset)
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.primary, Theme.accent],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(usable * fillFrac, 0) + (current < 0 ? 0 : inset * 2 - 7), height: 7)
                        .padding(.leading, inset)

                    ForEach(Array(kStages.enumerated()), id: \.offset) { i, s in
                        let x = inset + usable * CGFloat(i) / CGFloat(kStages.count - 1)
                        let reached = current >= i && current >= 0
                        let isCurrent = nodeIndex(of: stage) == i
                        Circle()
                            .fill(reached ? s.color : Theme.surface)
                            .frame(width: isCurrent ? height : height * 0.62,
                                   height: isCurrent ? height : height * 0.62)
                            .overlay(Circle().stroke(reached ? s.color : Theme.stroke, lineWidth: 2))
                            .overlay(
                                Image(systemName: isCurrent ? s.icon : "")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                            )
                            .position(x: x, y: height / 2)
                    }
                }
            }
            .frame(height: height)

            if showLabels {
                GeometryReader { geo in
                    let inset: CGFloat = height / 2
                    let usable = geo.size.width - inset * 2
                    ForEach(Array(kStages.enumerated()), id: \.offset) { i, s in
                        let x = inset + usable * CGFloat(i) / CGFloat(kStages.count - 1)
                        Text(s.shortName)
                            .font(Theme.caption(9))
                            .foregroundColor(nodeIndex(of: stage) == i ? s.color : Theme.textSecondary)
                            .fontWeight(nodeIndex(of: stage) == i ? .bold : .regular)
                            .fixedSize()
                            .position(x: x, y: 8)
                    }
                }
                .frame(height: 16)
            }
        }
    }
}

// MARK: - Interactive selector

struct MoltStagePicker: View {
    @Binding var selection: MoltStage
    var height: CGFloat = 40

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let inset: CGFloat = height / 2
                let usable = geo.size.width - inset * 2
                let current = nodeIndex(of: selection)
                let fillFrac = current < 0 ? 0 : CGFloat(current) / CGFloat(kStages.count - 1)

                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.stroke).frame(height: 8).padding(.horizontal, inset)
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.primary, Theme.accent],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(usable * fillFrac, 0) + (current < 0 ? 0 : inset), height: 8)
                        .padding(.leading, inset)

                    ForEach(Array(kStages.enumerated()), id: \.offset) { i, s in
                        let x = inset + usable * CGFloat(i) / CGFloat(kStages.count - 1)
                        let reached = current >= i && current >= 0
                        let isCurrent = current == i
                        Button(action: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = s }
                        }) {
                            Circle()
                                .fill(reached ? s.color : Theme.surface)
                                .frame(width: isCurrent ? height : height * 0.65,
                                       height: isCurrent ? height : height * 0.65)
                                .overlay(Circle().stroke(reached ? s.color : Theme.stroke, lineWidth: 2))
                                .overlay(Image(systemName: s.icon)
                                    .font(.system(size: isCurrent ? 14 : 11, weight: .bold))
                                    .foregroundColor(reached ? .white : Theme.textInactive))
                                .shadow(color: isCurrent ? s.color.opacity(0.4) : .clear, radius: 6, y: 2)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .position(x: x, y: height / 2)
                    }
                }
            }
            .frame(height: height)

            HStack(spacing: 0) {
                ForEach(kStages) { s in
                    Text(s.displayName)
                        .font(Theme.caption(9))
                        .foregroundColor(selection == s ? s.color : Theme.textSecondary)
                        .fontWeight(selection == s ? .bold : .regular)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
}
