/// Where a warranty stands on a given day.
enum WarrantyStatus: Hashable, Sendable {
    case noWarranty
    case covered(until: Day)
    case endingSoon(until: Day, daysLeft: Int)
    case expired(on: Day)

    /// From how many days before the end a warranty counts as ending soon.
    static let soonDays = 30

    /// Works out the status from the last day covered.
    init(end: Day?, today: Day) {
        guard let end else {
            self = .noWarranty
            return
        }
        let daysLeft = today.days(until: end)
        if daysLeft < 0 {
            self = .expired(on: end)
        } else if daysLeft <= Self.soonDays {
            self = .endingSoon(until: end, daysLeft: daysLeft)
        } else {
            self = .covered(until: end)
        }
    }
}
