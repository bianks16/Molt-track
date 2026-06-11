//
//  Components.swift
//  Molttrack
//
//  Reusable UI kit: action buttons (primary/secondary/boost/danger), cards,
//  chips, stat tiles, progress ring/bar, styled inputs, empty state and the
//  screen scaffold. iOS 14 safe (value-form overlay/background, custom
//  ButtonStyles instead of .bordered).
//

import SwiftUI

// MARK: - Button styles

struct ActionButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, boost, danger }
    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.heading(15))
            .foregroundColor(foreground)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .stroke(kind == .secondary ? Theme.stroke : Color.clear, lineWidth: 1.2)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
            .shadow(color: shadowColor, radius: 8, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.4, dampingFraction: 0.7))
    }

    private var foreground: Color {
        switch kind {
        case .primary, .danger: return Theme.textOnPrimary
        case .secondary: return Theme.textPrimary
        case .boost: return Theme.boostText
        }
    }
    @ViewBuilder
    private var background: some View {
        switch kind {
        case .primary: Theme.primaryGradient
        case .secondary: Theme.bgDeep
        case .boost: Theme.boostGradient
        case .danger: LinearGradient(colors: [Theme.danger, Theme.danger.opacity(0.82)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    private var shadowColor: Color {
        switch kind {
        case .boost: return Theme.warmGlow
        case .secondary: return .clear
        default: return Theme.shadow
        }
    }
}

/// Convenience button with optional SF Symbol.
struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var kind: ActionButtonStyle.Kind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let img = systemImage { Image(systemName: img) }
                Text(title)
            }
        }
        .buttonStyle(ActionButtonStyle(kind: kind, fullWidth: fullWidth))
    }
}

/// A label that looks like an ActionButton for use inside NavigationLink.
struct ActionLabel: View {
    let title: String
    var systemImage: String? = nil
    var kind: ActionButtonStyle.Kind = .primary

    var body: some View {
        HStack(spacing: 8) {
            if let img = systemImage { Image(systemName: img) }
            Text(title)
        }
        .font(Theme.heading(15))
        .foregroundColor(kind == .secondary ? Theme.textPrimary : (kind == .boost ? Theme.boostText : Theme.textOnPrimary))
        .padding(.vertical, 13).padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
        .background(labelBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
    }

    @ViewBuilder private var labelBackground: some View {
        switch kind {
        case .secondary: Theme.bgDeep
        case .boost: Theme.boostGradient
        case .danger: Color(hex: 0xEF4444)
        default: Theme.primaryGradient
        }
    }
}

// MARK: - Card container

struct CardView<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    let content: () -> Content
    init(padding: CGFloat = Theme.Space.m, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding; self.content = content
    }
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
            .shadow(color: Theme.shadow, radius: 10, x: 0, y: 5)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let img = systemImage {
                Image(systemName: img).foregroundColor(Theme.primary)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                if let s = subtitle {
                    Text(s).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Status chip

struct TagChip: View {
    let text: String
    var color: Color = Theme.primary
    var filled: Bool = false
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let img = systemImage { Image(systemName: img).font(.system(size: 9, weight: .bold)) }
            Text(text)
        }
        .font(Theme.caption(11))
        .foregroundColor(filled ? Theme.textOnPrimary : color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(filled ? color : color.opacity(0.16)))
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let label: String
    var systemImage: String
    var tint: Color = Theme.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: systemImage).font(.system(size: 15, weight: .bold)).foregroundColor(tint)
                Spacer()
            }
            Text(value).font(Theme.title(22)).foregroundColor(Theme.textPrimary)
            Text(label).font(Theme.caption()).foregroundColor(Theme.textSecondary)
        }
        .padding(Theme.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(tint.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Progress ring

struct ProgressRing: View {
    var progress: Double           // 0...100
    var size: CGFloat = 64
    var lineWidth: CGFloat = 8
    var tint: Color = Theme.primary

    var body: some View {
        ZStack {
            Circle().stroke(Theme.stroke, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 100) / 100))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(progress.rounded()))%")
                .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                .foregroundColor(Theme.textPrimary)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Linear progress bar

struct ProgressBar: View {
    var progress: Double           // 0...100
    var tint: Color = Theme.primary
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.stroke)
                Capsule().fill(tint)
                    .frame(width: geo.size.width * CGFloat(min(max(progress, 0), 100) / 100))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Styled inputs

struct LabeledField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            TextField(placeholder, text: $text)
                .font(Theme.body())
                .foregroundColor(Theme.textPrimary)
                .keyboardType(keyboard)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }
}

struct LabeledIntField: View {
    let label: String
    @Binding var value: Int
    var suffix: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            HStack {
                TextField("0", text: Binding(
                    get: { value == 0 ? "" : "\(value)" },
                    set: { value = Int($0.filter { $0.isNumber }) ?? 0 }
                ))
                .keyboardType(.numberPad)
                .font(Theme.body())
                .foregroundColor(Theme.textPrimary)
                if !suffix.isEmpty {
                    Text(suffix).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    var systemImage: String = "tray"
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 40, weight: .light))
                .foregroundColor(Theme.primary.opacity(0.7))
            Text(title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
            Text(message).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}

// MARK: - Toast (inline confirmation)

struct ToastBar: View {
    let text: String
    var systemImage: String = "checkmark.circle.fill"
    var tint: Color = Theme.success
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage).foregroundColor(tint)
            Text(text).font(Theme.body()).foregroundColor(Theme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(tint.opacity(0.4), lineWidth: 1))
        .shadow(color: Theme.shadow, radius: 8, y: 3)
    }
}

// MARK: - Screen scaffold (title bar + scroll content on the feather backdrop)

struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var showFeathers: Bool = true
    let content: () -> Content

    init(_ title: String, subtitle: String? = nil, showFeathers: Bool = true,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.subtitle = subtitle
        self.showFeathers = showFeathers; self.content = content
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    if let s = subtitle {
                        Text(s).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    }
                }
                .padding(.top, 4)
                content()
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 110)   // clear the custom tab bar
        }
        .featherScreen(showFeathers: showFeathers)
    }
}
