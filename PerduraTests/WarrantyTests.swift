import Foundation
import Testing

@testable import Perdura

struct WarrantyTests {
    private let today = TestSupport.day("2026-06-15")

    @Test
    func lastsThreeYearsUnlessChanged() {
        #expect(TestSupport.purchase(on: "2026-03-01").warrantyEnd == TestSupport.day("2029-03-01"))
    }

    @Test
    func countsFromTheDayItArrived() {
        var purchase = TestSupport.purchase(on: "2026-03-01")
        purchase.deliveredOn = TestSupport.day("2026-03-20")
        #expect(purchase.warrantyEnd == TestSupport.day("2029-03-20"))
    }

    @Test
    func canEndOnAPickedDayOrNotExist() {
        var purchase = TestSupport.purchase()
        purchase.warranty = .until(TestSupport.day("2027-01-01"))
        #expect(purchase.warrantyEnd == TestSupport.day("2027-01-01"))
        purchase.warranty = .noWarranty
        #expect(purchase.warrantyEnd == nil)
        #expect(purchase.status(on: today) == .noWarranty)
    }

    @Test
    func changesStatusOnTheRightDays() {
        let end = { (days: Int) in today.adding(days: days) }
        #expect(WarrantyStatus(end: end(31), today: today) == .covered(until: end(31)))
        #expect(WarrantyStatus(end: end(30), today: today) == .endingSoon(until: end(30), daysLeft: 30))
        #expect(WarrantyStatus(end: today, today: today) == .endingSoon(until: today, daysLeft: 0))
        #expect(WarrantyStatus(end: end(-1), today: today) == .expired(on: end(-1)))
    }

    @Test
    func countsDaysToTheEndAndThenWholeMonths() {
        #expect(TimeLeft(from: today, until: today) == .days(0))
        #expect(TimeLeft(from: today, until: today.adding(days: 1)) == .days(1))
        #expect(TimeLeft(from: today, until: today.adding(days: 90)) == .days(90))
        #expect(TimeLeft(from: today, until: today.adding(days: 91)) == .months(2))
        // One day short of three years: never more than there is.
        #expect(TimeLeft(from: today, until: today.adding(months: 36).adding(days: -1)) == .months(35))
        #expect(TimeLeft(from: today, until: today.adding(days: -5)) == .days(0))
    }

    @Test
    func knowsWhichShareIsLeft() {
        var purchase = TestSupport.purchase(on: "2026-06-15")
        purchase.warranty = .until(today.adding(days: 100))
        #expect(purchase.shareLeft(on: today) == 1)
        #expect(purchase.shareLeft(on: today.adding(days: 75)) == 0.25)
        #expect(purchase.shareLeft(on: today.adding(days: 100)) == 0)
        #expect(purchase.shareLeft(on: today.adding(days: 500)) == 0)
        // Bought on a day still to come, such as an order paid in advance.
        #expect(purchase.shareLeft(on: today.adding(days: -10)) == 1)
    }

    @Test
    func aWarrantyWithoutLengthHasNothingLeft() {
        var purchase = TestSupport.purchase(on: "2026-06-15")
        purchase.warranty = .until(today)
        #expect(purchase.shareLeft(on: today) == 0)
        purchase.warranty = .noWarranty
        #expect(purchase.shareLeft(on: today) == 0)
    }

    @Test
    func isStoredAndReadBack() throws {
        let all: [Warranty] = [.noWarranty, .months(18), .until(today)]
        #expect(try JSONDecoder().decode([Warranty].self, from: JSONEncoder().encode(all)) == all)
    }

    @Test
    func aStoredWarrantyFindsItsChoiceInTheForm() {
        #expect(WarrantyTerm(.months(36)) == .threeYears)
        #expect(WarrantyTerm(.months(18)) == .eighteenMonths)
        #expect(WarrantyTerm(.months(7)) == .otherDate)
        #expect(WarrantyTerm(.until(today)) == .otherDate)
        #expect(WarrantyTerm(.noWarranty) == .noWarranty)
    }
}
