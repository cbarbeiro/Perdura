/// One notice that a warranty is about to end.
struct Reminder: Hashable, Sendable {
    let id: String
    /// The day it is shown.
    let day: Day
    /// How many days the warranty has left on that day.
    let daysLeft: Int
}
