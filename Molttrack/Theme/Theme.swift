//
//  Theme.swift
//  Molttrack
//
//  Central design system for Molt Track: a soft "feathery" palette (adaptive
//  light/dark), gradients, typography, spacing tokens and cached formatters.
//  All APIs used here are iOS 14.0 safe.
//

import SwiftUI
import UIKit

// MARK: - Dynamic color helper

extension Color {
    /// Builds a color that adapts to the active interface style.
    /// `preferredColorScheme` (set from Settings) flips these automatically.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }

    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }
}

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }
}

// MARK: - Theme namespace

enum Theme {

    // Backgrounds & surfaces
    static let bg         = Color.dynamic(light: 0xF7F9FB, dark: 0x0E141B)
    static let bgDeep     = Color.dynamic(light: 0xEBEFF4, dark: 0x131C26)
    static let surface    = Color.dynamic(light: 0xFFFFFF, dark: 0x1A2530)
    static let surfaceAlt = Color.dynamic(light: 0xF2F6F9, dark: 0x20303C)
    static let stroke     = Color.dynamic(light: 0xDEE5EC, dark: 0x2C3A47)

    // Primary "feather" slate-blue
    static let primary       = Color.dynamic(light: 0x64748B, dark: 0x94A3B8)
    static let primaryActive = Color.dynamic(light: 0x475569, dark: 0xB6C2D2)
    static let primaryHi     = Color.dynamic(light: 0x94A3B8, dark: 0x64748B)

    // Warm "protein/boost" amber
    static let accent     = Color.dynamic(light: 0xF59E0B, dark: 0xFBBF24)
    static let accentHi   = Color.dynamic(light: 0xFBBF24, dark: 0xFCD34D)

    // Status colors (laying / molting / pause / problem)
    static let laying  = Color.dynamic(light: 0x22C55E, dark: 0x34D399)
    static let molting = Color.dynamic(light: 0x64748B, dark: 0x94A3B8)
    static let pause   = Color.dynamic(light: 0xF59E0B, dark: 0xFBBF24)
    static let danger  = Color.dynamic(light: 0xEF4444, dark: 0xF87171)

    // Semantic aliases
    static let success = laying
    static let warning = accent
    static let info    = Color.dynamic(light: 0x3B82F6, dark: 0x60A5FA)

    // Text
    static let textPrimary   = Color.dynamic(light: 0x1E293B, dark: 0xEAF0F6)
    static let textSecondary = Color.dynamic(light: 0x51607A, dark: 0x97A8C0)
    static let textInactive  = Color.dynamic(light: 0x97A3B5, dark: 0x5F6E80)
    static let textOnPrimary = Color(hex: 0xFFFFFF)
    static let boostText     = Color(hex: 0x3A2406)

    // Glows & shadow
    static let featherGlow = Color(hex: 0x64748B, alpha: 0.18)
    static let warmGlow    = Color(hex: 0xF59E0B, alpha: 0.20)
    static let shadow      = Color(hex: 0x1E293B, alpha: 0.08)

    // Gradients
    static var background: LinearGradient {
        LinearGradient(colors: [bg, bgDeep],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primary, primaryActive],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var boostGradient: LinearGradient {
        LinearGradient(colors: [accent, accentHi],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // Spacing scale
    enum Space {
        static let xs: CGFloat = 6
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let xl: CGFloat = 32
    }

    // Corner radii
    enum Radius {
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let pill: CGFloat = 100
    }

    // Typography (rounded system fonts)
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func heading(_ size: CGFloat = 19) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func mono(_ size: CGFloat = 13) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}

// MARK: - Formatters (cached; .formatted() is iOS 15+, so we use these everywhere)

enum Formatters {
    static func decimal(_ value: Double, digits: Int = 1) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = digits
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded()))%"
    }

    private static let medium: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f
    }()
    private static let shortDay: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()
    private static let monthYear: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f
    }()
    private static let weekdayDay: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE d"; return f
    }()

    static func date(_ d: Date) -> String { medium.string(from: d) }
    static func dayMonth(_ d: Date) -> String { shortDay.string(from: d) }
    static func monthTitle(_ d: Date) -> String { monthYear.string(from: d) }
    static func weekday(_ d: Date) -> String { weekdayDay.string(from: d) }

    /// Whole weeks between two days (rounded).
    static func weeksBetween(_ a: Date, _ b: Date) -> Int {
        let days = daysBetween(a, b)
        return Int((Double(days) / 7.0).rounded())
    }

    static func daysBetween(_ a: Date, _ b: Date) -> Int {
        Calendar.current.dateComponents([.day],
            from: Calendar.current.startOfDay(for: a),
            to: Calendar.current.startOfDay(for: b)).day ?? 0
    }

    static func relativeDays(to date: Date) -> String {
        let days = daysBetween(Date(), date)
        if days == 0 { return "Today" }
        if days == 1 { return "Tomorrow" }
        if days == -1 { return "Yesterday" }
        if days > 0 { return "in \(days)d" }
        return "\(-days)d ago"
    }
}

// MARK: - Keyboard dismissal (no @FocusState on iOS 14)

extension UIApplication {
    func dismissKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
