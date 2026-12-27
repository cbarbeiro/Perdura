/// How much time a warranty still has, in the unit people think in.
enum TimeLeft: Hashable, Sendable {
    case days(Int)
    case months(Int)

    /// Up to how many days they are counted one by one; from there on, whole months.
    static let lastDays = 90

    /// Works out the time from a day to the last day covered. Months are rounded down, so that the
    /// app never promises more than there is.
    init(from today: Day, until end: Day) {
        let days = max(0, today.days(until: end))
        self = days <= Self.lastDays ? .days(days) : .months(today.months(until: end))
    }

    /// The number alone.
    var count: Int {
        switch self {
        case .days(let count), .months(let count): count
        }
    }
}
