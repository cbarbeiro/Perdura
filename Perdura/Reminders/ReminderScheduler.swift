import Foundation
import UserNotifications

/// Hands the planned reminders to iOS.
enum ReminderScheduler {
    /// The plan being carried out, which the next one waits for.
    @MainActor private static var current: Task<Void, Never>?
    /// How many plans there have been, so that only the newest of those waiting is carried out.
    @MainActor private static var planCount = 0

    /// Replaces every waiting reminder with the given ones.
    ///
    /// One plan at a time, and the newest last: otherwise an old plan could add back a reminder that a
    /// newer one had removed.
    @MainActor
    static func replaceAll(with reminders: [Reminder]) async {
        planCount += 1
        let number = planCount
        let earlier = current
        let plan = Task {
            await earlier?.value
            guard number == planCount else { return }
            await carryOut(reminders)
        }
        current = plan
        await plan.value
    }

    /// Whether the user has refused the app's notices.
    static func isBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// The notice as iOS takes it: at the planned hour of the day, wherever the iPhone then is.
    static func request(for reminder: Reminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "A warranty is ending")
        content.body = String(localized: "It has \(reminder.daysLeft) days left. Open Perdura to see which one.")
        content.sound = .default

        let moment = DateComponents(
            calendar: Calendar(identifier: .gregorian),
            year: reminder.day.year, month: reminder.day.month, day: reminder.day.day, hour: ReminderPlan.hour
        )
        return UNNotificationRequest(
            identifier: reminder.id,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: moment, repeats: false)
        )
    }

    /// Removes what is no longer planned and adds the rest. A reminder that stays is replaced in one
    /// step, so stopping halfway loses none.
    ///
    /// The user is asked for permission only once there is something to remind them of. The text never
    /// says what was bought: it can appear on a locked screen.
    private static func carryOut(_ reminders: [Reminder]) async {
        let center = UNUserNotificationCenter.current()
        let planned = Set(reminders.map(\.id))
        let waiting = await waitingIdentifiers()
        center.removePendingNotificationRequests(withIdentifiers: waiting.filter { !planned.contains($0) })
        guard !reminders.isEmpty, await isAllowed() else { return }
        for reminder in reminders {
            try? await center.add(request(for: reminder))
        }
    }

    private static func waitingIdentifiers() async -> [String] {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                continuation.resume(returning: requests.map(\.identifier))
            }
        }
    }

    /// Whether iOS shows the app's notices, asking the user the first time.
    private static func isAllowed() async -> Bool {
        let center = UNUserNotificationCenter.current()
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .notDetermined: return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default: return false
        }
    }
}
