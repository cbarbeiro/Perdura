import Foundation

/// A calendar day, without a time or a time zone: what a receipt or a warranty means by a date.
///
/// Dates are kept in this form so that travelling, or a change of clocks, never moves the end of a
/// warranty to another day.
struct Day: Hashable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    /// The years the app accepts; anything else is a reading mistake.
    static let acceptedYears = 1900...2200

    /// Makes a day, or nothing when the calendar has no such day.
    init?(year: Int, month: Int, day: Int) {
        guard Self.acceptedYears.contains(year) else { return nil }
        let parts = DateComponents(year: year, month: month, day: day)
        guard parts.isValidDate(in: Self.calendar(in: .gmt)) else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day a moment falls on, in a time zone.
    ///
    /// A moment outside the accepted years becomes the first or the last day accepted: a day that
    /// could be stored but not read back would make the whole library unreadable.
    init(_ date: Date, in timeZone: TimeZone = .current) {
        let parts = Self.calendar(in: timeZone).dateComponents([.era, .year, .month, .day], from: date)
        let isBeforeOurEra = parts.era == 0
        let number = isBeforeOurEra ? 0 : parts.year ?? 2000
        if number > Self.acceptedYears.upperBound {
            (year, month, day) = (Self.acceptedYears.upperBound, 12, 31)
        } else if number < Self.acceptedYears.lowerBound {
            (year, month, day) = (Self.acceptedYears.lowerBound, 1, 1)
        } else {
            (year, month, day) = (number, parts.month ?? 1, parts.day ?? 1)
        }
    }

    /// The moments a date picker may offer.
    static var selectable: ClosedRange<Date> {
        Day(.distantPast).date()...Day(.distantFuture).date()
    }

    /// Reads a day written without separators, such as 20260301, as the invoice code does.
    init?(compact text: String) {
        guard text.utf8.count == 8, let number = Self.number(text) else { return nil }
        self.init(year: number / 10_000, month: number / 100 % 100, day: number % 100)
    }

    /// Reads a day written as 2026-03-01, the form the app stores.
    init?(stored text: String) {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false).map { Self.number(String($0)) }
        guard parts.count == 3, let year = parts[0], let month = parts[1], let day = parts[2] else { return nil }
        self.init(year: year, month: month, day: day)
    }

    /// The day as 2026-03-01.
    var stored: String {
        [Self.padded(year, to: 4), Self.padded(month, to: 2), Self.padded(day, to: 2)].joined(separator: "-")
    }

    /// The day as a moment, at noon unless another hour is given, so that no change of clocks can
    /// push it to the day before.
    func date(in timeZone: TimeZone = .current, hour: Int = 12) -> Date {
        let parts = DateComponents(year: year, month: month, day: day, hour: hour)
        return Self.calendar(in: timeZone).date(from: parts) ?? .distantPast
    }

    /// The day some months later. When that month is shorter, its last day.
    func adding(months: Int) -> Day {
        adding(.month, months)
    }

    /// The day some days later, or earlier for a negative number.
    func adding(days: Int) -> Day {
        adding(.day, days)
    }

    /// How many days there are from this day to another; negative when the other is earlier.
    func days(until other: Day) -> Int {
        let calendar = Self.calendar(in: .gmt)
        return calendar.dateComponents([.day], from: date(in: .gmt), to: other.date(in: .gmt)).day ?? 0
    }

    /// How many whole months there are from this day to another; negative when the other is earlier.
    func months(until other: Day) -> Int {
        let calendar = Self.calendar(in: .gmt)
        return calendar.dateComponents([.month], from: date(in: .gmt), to: other.date(in: .gmt)).month ?? 0
    }

    /// The Gregorian calendar in a time zone, whatever calendar the iPhone shows.
    static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    private func adding(_ unit: Calendar.Component, _ value: Int) -> Day {
        let start = date(in: .gmt)
        let end = Self.calendar(in: .gmt).date(byAdding: unit, value: value, to: start)
        return Day(end ?? start, in: .gmt)
    }

    private static func number(_ text: String) -> Int? {
        guard !text.isEmpty, text.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
        return Int(text)
    }

    private static func padded(_ number: Int, to length: Int) -> String {
        let digits = String(number)
        return String(repeating: "0", count: max(0, length - digits.count)) + digits
    }
}

extension Day: Comparable {
    static func < (left: Day, right: Day) -> Bool {
        (left.year, left.month, left.day) < (right.year, right.month, right.day)
    }
}

extension Day: Codable {
    init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard let day = Day(stored: text) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "Not a day in the form 2026-03-01")
            )
        }
        self = day
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(stored)
    }
}
