import Foundation
import Testing

@testable import Perdura

struct DayTests {
    @Test(arguments: ["2026-02-30", "2025-02-29", "2026-13-01", "2026-00-10", "1800-01-01", "2026-3", "", "abcd-ef-gh"])
    func refusesDaysThatDoNotExist(text: String) {
        #expect(Day(stored: text) == nil)
    }

    @Test
    func readsTheInvoiceForm() {
        #expect(Day(compact: "20260301") == TestSupport.day("2026-03-01"))
        #expect(Day(compact: "20260231") == nil)
        #expect(Day(compact: "2026-3-1") == nil)
        #expect(Day(compact: "+2026301") == nil)
    }

    @Test(arguments: [
        ("2026-03-01", 36, "2029-03-01"),
        ("2026-01-31", 1, "2026-02-28"),
        ("2024-02-29", 36, "2027-02-28"),
        ("2024-02-29", 48, "2028-02-29"),
        ("2026-12-15", 1, "2027-01-15"),
    ])
    func addsMonths(start: String, months: Int, end: String) {
        #expect(TestSupport.day(start).adding(months: months) == TestSupport.day(end))
    }

    @Test(arguments: [
        ("2026-03-15", "2026-04-15", 1),
        ("2026-03-15", "2026-04-14", 0),
        ("2026-06-15", "2029-06-14", 35),
        ("2026-06-15", "2026-04-15", -2),
    ])
    func countsWholeMonths(start: String, end: String, months: Int) {
        #expect(TestSupport.day(start).months(until: TestSupport.day(end)) == months)
    }

    @Test
    func countsDaysAcrossClockChanges() {
        // The clocks in Portugal go forward on 29 March 2026.
        #expect(TestSupport.day("2026-03-28").days(until: TestSupport.day("2026-03-30")) == 2)
        #expect(TestSupport.day("2026-03-30").days(until: TestSupport.day("2026-03-28")) == -2)
    }

    @Test(arguments: ["Europe/Lisbon", "Pacific/Auckland", "America/Los_Angeles", "Pacific/Kiritimati"])
    func survivesTheTripThroughADate(zone: String) throws {
        let timeZone = try #require(TimeZone(identifier: zone))
        let day = TestSupport.day("2026-03-29")
        #expect(Day(day.date(in: timeZone), in: timeZone) == day)
    }

    @Test
    func everyMomentBecomesADayThatCanBeReadBack() throws {
        let moments: [Date] = [
            .distantPast, .distantFuture, Date(timeIntervalSince1970: 32_500_000_000),
            Date(timeIntervalSince1970: -99_999_999_999), Date(timeIntervalSince1970: 1e14),
        ]
        for moment in moments {
            let day = Day(moment)
            #expect(Day(stored: day.stored) == day)
        }
        #expect(Day(Date(timeIntervalSince1970: 32_500_000_000)) == TestSupport.day("2200-12-31"))
        #expect(TestSupport.day("2190-06-01").adding(months: 360) == TestSupport.day("2200-12-31"))
        #expect(Day.selectable.contains(.now))
    }

    @Test(arguments: [("en-GB", "1 Mar 2029"), ("pt-PT", "01/03/2029")])
    func isWrittenAsInTheDatePickers(language: String, text: String) {
        let format = Theme.dateFormat.locale(Locale(identifier: language))
        #expect(TestSupport.day("2029-03-01").date().formatted(format) == text)
    }

    @Test
    func isStoredAsText() throws {
        let data = try JSONEncoder().encode([TestSupport.day("2026-03-01")])
        #expect(String(data: data, encoding: .utf8) == "[\"2026-03-01\"]")
        #expect(try JSONDecoder().decode([Day].self, from: data) == [TestSupport.day("2026-03-01")])
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode([Day].self, from: Data("[\"2026-02-30\"]".utf8))
        }
    }
}
