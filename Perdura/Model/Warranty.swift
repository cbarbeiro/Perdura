/// How long a purchase is covered.
enum Warranty: Hashable, Codable, Sendable {
    case noWarranty
    /// A number of months, counted from the day the warranty starts.
    case months(Int)
    /// A day the user typed: the last day covered.
    case until(Day)

    /// The legal warranty of new goods in Portugal, in months.
    static let legalMonths = 36

    /// The last day covered, or nothing when there is no warranty.
    func end(from start: Day) -> Day? {
        switch self {
        case .noWarranty: nil
        case .months(let months): start.adding(months: months)
        case .until(let day): day
        }
    }
}
