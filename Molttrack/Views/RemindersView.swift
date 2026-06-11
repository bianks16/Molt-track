//
//  RemindersView.swift  (Screen 13 — Reminders)
//  Molttrack
//
//  Real local notifications: check molt stage, add protein and an expected
//  lay-return nudge. Toggles request permission and schedule/cancel real
//  UNUserNotificationCenter requests. iOS 14 safe.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager

    @AppStorage("reminder.stage.enabled") private var stageOn = false
    @AppStorage("reminder.stage.hour") private var stageHour = 8
    @AppStorage("reminder.protein.enabled") private var proteinOn = false
    @AppStorage("reminder.protein.hour") private var proteinHour = 7
    @AppStorage("reminder.returnLay.enabled") private var returnOn = false
    @AppStorage("reminder.returnLay.hour") private var returnHour = 9

    @State private var toast: String?

    var body: some View {
        ScreenScaffold("Reminders", subtitle: "Local nudges, on this device") {
            if let t = toast { ToastBar(text: t) }

            CardView {
                HStack(spacing: 10) {
                    Image(systemName: notifications.isAuthorized ? "bell.fill" : "bell.slash.fill")
                        .foregroundColor(notifications.isAuthorized ? Theme.laying : Theme.warning)
                    Text(notifications.isAuthorized ? "Notifications allowed." : "Toggle a reminder to grant permission.")
                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    Spacer()
                }
            }

            reminderCard(kind: .stage, isOn: $stageOn, hour: $stageHour,
                         schedule: { notifications.scheduleDaily(kind: .stage, hour: stageHour, body: ReminderKind.stage.defaultBody) })

            reminderCard(kind: .protein, isOn: $proteinOn, hour: $proteinHour,
                         schedule: { notifications.scheduleDaily(kind: .protein, hour: proteinHour, body: proteinBody) })

            // Return-to-lay (one-off, near the predicted date)
            CardView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: ReminderKind.returnLay.icon).foregroundColor(Theme.accent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(ReminderKind.returnLay.displayName).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            Text(returnSubtitle).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        }
                        Spacer()
                        Toggle("", isOn: $returnOn)
                            .labelsHidden().toggleStyle(SwitchToggleStyle(tint: Theme.accent))
                            .onChange(of: returnOn) { on in handleReturn(on) }
                    }
                    if returnOn {
                        Stepper(value: $returnHour, in: 0...23) {
                            Text("Time: \(String(format: "%02d:00", returnHour))").font(Theme.body()).foregroundColor(Theme.textPrimary)
                        }
                        .onChange(of: returnHour) { _ in if returnOn { scheduleReturn() } }
                    }
                }
            }

            ActionButton(title: "Send Test Notification", systemImage: "paperplane.fill", kind: .secondary) {
                notifications.requestAuthorization { granted in
                    if granted { notifications.sendTestNotification(body: "Test — your molt reminders are working.")
                        flash("Test scheduled (3s)") }
                    else { flash("Permission denied in Settings") }
                }
            }
        }
        .onAppear { notifications.refreshStatus() }
    }

    // MARK: - Daily reminder card

    private func reminderCard(kind: ReminderKind, isOn: Binding<Bool>, hour: Binding<Int>, schedule: @escaping () -> Void) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: kind.icon).foregroundColor(Theme.primary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(kind.displayName).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Text("Daily reminder").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: isOn)
                        .labelsHidden().toggleStyle(SwitchToggleStyle(tint: Theme.accent))
                        .onChange(of: isOn.wrappedValue) { on in handleDaily(kind: kind, on: on, isOn: isOn, schedule: schedule) }
                }
                if isOn.wrappedValue {
                    Stepper(value: hour, in: 0...23) {
                        Text("Time: \(String(format: "%02d:00", hour.wrappedValue))").font(Theme.body()).foregroundColor(Theme.textPrimary)
                    }
                    .onChange(of: hour.wrappedValue) { _ in if isOn.wrappedValue { schedule() } }
                }
            }
        }
    }

    private func handleDaily(kind: ReminderKind, on: Bool, isOn: Binding<Bool>, schedule: @escaping () -> Void) {
        if on {
            notifications.requestAuthorization { granted in
                if granted { schedule(); flash("\(kind.displayName) reminder set") }
                else { isOn.wrappedValue = false; flash("Permission denied in Settings") }
            }
        } else {
            notifications.cancel(kind: kind)
            flash("\(kind.displayName) reminder off")
        }
    }

    private func handleReturn(_ on: Bool) {
        if on {
            notifications.requestAuthorization { granted in
                if granted { scheduleReturn(); flash("Lay-return reminder set") }
                else { returnOn = false; flash("Permission denied in Settings") }
            }
        } else {
            notifications.cancel(kind: .returnLay)
            flash("Lay-return reminder off")
        }
    }

    private func scheduleReturn() {
        let date = store.soonestReturnDate ?? Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        notifications.scheduleOnDate(kind: .returnLay, date: date, hour: returnHour, body: returnBody)
    }

    private var returnSubtitle: String {
        if let d = store.soonestReturnDate { return "Predicted: \(Formatters.date(d))" }
        return "No active molt — set for ~30 days out"
    }
    private var returnBody: String {
        if let d = store.soonestReturnDate { return "Hens should be returning to lay around \(Formatters.date(d))." }
        return ReminderKind.returnLay.defaultBody
    }
    private var proteinBody: String {
        "\(store.moltingHeadcount) bird(s) molting — keep feed protein near \(store.recommendedProteinPct)%."
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { withAnimation { toast = nil } }
    }
}
