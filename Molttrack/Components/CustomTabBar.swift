//
//  CustomTabBar.swift
//  Molttrack
//
//  Custom themed tab bar (not the system TabView chrome). iOS 14 safe.
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case board, eggs, boost, insights, more
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .board: return "Board"
        case .eggs: return "Eggs"
        case .boost: return "Boost"
        case .insights: return "Insights"
        case .more: return "More"
        }
    }
    var icon: String {
        switch self {
        case .board: return "bird.fill"
        case .eggs: return "oval.portrait.fill"
        case .boost: return "fork.knife"
        case .insights: return "chart.line.uptrend.xyaxis"
        case .more: return "ellipsis.circle.fill"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab
    var badge: Int = 0   // shown on the Board tab (birds needing attention)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            Image(systemName: tab.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundColor(selection == tab ? Theme.accent : Theme.textInactive)
                                .scaleEffect(selection == tab ? 1.14 : 1.0)
                            if tab == .board && badge > 0 {
                                Text("\(badge)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(4)
                                    .background(Circle().fill(Theme.danger))
                                    .offset(x: 12, y: -10)
                            }
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: selection == tab ? .bold : .medium, design: .rounded))
                            .foregroundColor(selection == tab ? Theme.accent : Theme.textInactive)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .padding(.horizontal, 6)
        .background(
            BlurView(style: .systemThinMaterial)
                .overlay(Theme.surface.opacity(0.55))
                .overlay(Rectangle().fill(Theme.stroke).frame(height: 1), alignment: .top)
                .edgesIgnoringSafeArea(.bottom)
        )
    }
}
