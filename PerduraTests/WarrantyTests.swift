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
