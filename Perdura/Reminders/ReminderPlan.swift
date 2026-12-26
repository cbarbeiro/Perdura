import Foundation

/// Works out which reminders the iPhone should hold.
enum ReminderPlan {
    /// How many days before the end each reminder comes.
    static let leadDays = [30, 7]
    /// The hour of the day they come at.
    static let hour = 10
    /// How many are handed to iOS at once, the soonest first. iOS keeps a limited number for each
    /// app, commonly given as 64; the rest follow as the app is opened.
    static let limit = 60

    /// The reminders still to come.
    static func reminders(
        for purchases: [Purchase], after now: Date, in timeZone: TimeZone = .current
    ) -> [Reminder] {
        let all = purchases.flatMap { purchase -> [Reminder] in
            guard let end = purchase.warrantyEnd else { return [] }
            return leadDays.map { days in
                Reminder(
                    id: "\(purchase.id.uuidString)-\(days)",
                    day: end.adding(days: -days),
                    daysLeft: days
                )
            }
        }
        return Array(
            all.filter { $0.day.date(in: timeZone, hour: hour) > now }
                .sorted { ($0.day, $0.id) < ($1.day, $1.id) }
                .prefix(limit)
        )
    }
}
