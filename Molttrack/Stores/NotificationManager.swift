//
//  NotificationManager.swift
//  Molttrack
//
//  Real local-notification scheduling for molt reminders (check stage, add
//  protein, expected lay return). Uses UNUserNotificationCenter (iOS 10+,
//  fully iOS 14 safe). No remote push.
//

import UserNotifications

enum ReminderKind: String, CaseIterable, Identifiable {
    case stage, protein, returnLay
    var id: String { rawValue }

    var notificationID: String { "molttrack.reminder.\(rawValue)" }
    var title: String {
        switch self {
        case .stage: return "Molt Track — Check Stage"
        case .protein: return "Molt Track — Protein Boost"
        case .returnLay: return "Molt Track — Lay Return"
        }
    }
    var displayName: String {
        switch self {
        case .stage: return "Check molt stage"
        case .protein: return "Add protein"
        case .returnLay: return "Expected lay return"
        }
    }
    var defaultBody: String {
        switch self {
        case .stage: return "Peek at your hens and log any change in molt stage."
        case .protein: return "Top up the high-protein feed/treats for molting birds."
        case .returnLay: return "A molting hen is due back in lay — watch for fresh eggs."
        }
    }
    var icon: String {
        switch self {
        case .stage: return "wind"
        case .protein: return "fork.knife"
        case .returnLay: return "checkmark.circle.fill"
        }
    }
    /// Stage & protein repeat daily; return is a one-off near the predicted date.
    var isDaily: Bool { self != .returnLay }
    var storageKey: String { "reminder.\(rawValue).enabled" }
    var hourKey: String { "reminder.\(rawValue).hour" }
    var defaultHour: Int {
        switch self {
        case .stage: return 8
        case .protein: return 7
        case .returnLay: return 9
        }
    }
}

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isAuthorized = false

    init() { refreshStatus() }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = (settings.authorizationStatus == .authorized
                                     || settings.authorizationStatus == .provisional)
            }
        }
    }

    /// Requests permission; calls back on the main thread with the result.
    func requestAuthorization(_ completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                completion(granted)
            }
        }
    }

    /// Schedules a daily-repeating reminder.
    func scheduleDaily(kind: ReminderKind, hour: Int, minute: Int = 0, body: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [kind.notificationID])

        let content = UNMutableNotificationContent()
        content.title = kind.title
        content.body = body
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: kind.notificationID, content: content, trigger: trigger),
                   withCompletionHandler: nil)
    }

    /// Schedules a one-off reminder on a specific date (used for "lay return").
    func scheduleOnDate(kind: ReminderKind, date: Date, hour: Int, body: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [kind.notificationID])

        // Don't schedule a notification in the past.
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: max(date, Date()))
        comps.hour = hour
        comps.minute = 0
        guard let fireDate = cal.date(from: comps), fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = kind.title
        content.body = body
        content.sound = .default

        let triggerComps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComps, repeats: false)
        center.add(UNNotificationRequest(identifier: kind.notificationID, content: content, trigger: trigger),
                   withCompletionHandler: nil)
    }

    func cancel(kind: ReminderKind) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [kind.notificationID])
    }

    func cancelAll() {
        let ids = ReminderKind.allCases.map { $0.notificationID }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// Fires a one-off confirmation so the user immediately sees it working.
    func sendTestNotification(body: String) {
        let content = UNMutableNotificationContent()
        content.title = "Molt Track"
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger),
            withCompletionHandler: nil)
    }
}
