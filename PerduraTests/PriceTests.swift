import Foundation
import Testing

@testable import Perdura

struct PriceTests {
    @Test(arguments: [
        ("24,20", "24.20"), ("24.20", "24.20"), ("24", "24"), ("24,5", "24.5"), ("1.234,56", "1234.56"),
        ("1,234.56", "1234.56"), ("1.234", "1234"), ("1 234,56 €", "1234.56"), ("0,99", "0.99"),
        ("1.234.567", "1234567"),
    ])
    func readsWhatPeopleType(typed: String, expected: String) {
        #expect(Price.parse(typed) == Decimal(string: expected, locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test(arguments: ["", "abc", "-5", "1,2,3", "12.34.56", ",5", "5,", "12345,678", "0,999", "0.123.456", "1e5", "99999999999999999999999"])
    func refusesTheRest(typed: String) {
        #expect(Price.parse(typed) == nil)
    }

    @Test
    func writesWithTheLocalesComma() {
        #expect(Price.text(Decimal(1234.5), locale: Locale(identifier: "pt_PT")) == "1234,50")
        #expect(Price.text(Decimal(1234.5), locale: Locale(identifier: "en_GB")) == "1234.50")
    }
}
