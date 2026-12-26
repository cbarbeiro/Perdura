import Foundation
import Testing

@testable import Perdura

struct PurchaseGroupsTests {
    private let today = TestSupport.day("2026-06-15")
    private let kitchen = UUID()

    private var purchases: [Purchase] {
        func make(_ name: String, endingIn days: Int?, area: UUID? = nil) -> Purchase {
            var purchase = TestSupport.purchase(name, on: "2024-01-01")
            purchase.warranty = days.map { .until(today.adding(days: $0)) } ?? .noWarranty
            purchase.areaID = area
            return purchase
        }
        return [
            make("Far", endingIn: 400, area: kitchen),
            make("Near", endingIn: 60),
            make("Later this month", endingIn: 20),
            make("Tomorrow", endingIn: 1, area: kitchen),
            make("Long gone", endingIn: -300),
            make("Just gone", endingIn: -1),
            make("Gift", endingIn: nil),
        ]
    }

    @Test
    func sortsIntoSectionsWithTheMostPressingFirst() {
        let groups = PurchaseGroups(purchases, areaID: nil, search: "", today: today)
        #expect(groups.endingSoon.map(\.name) == ["Tomorrow", "Later this month"])
        #expect(groups.covered.map(\.name) == ["Near", "Far"])
        #expect(groups.withoutWarranty.map(\.name) == ["Gift"])
        #expect(groups.expired.map(\.name) == ["Just gone", "Long gone"])
    }

    @Test
    func showsOneArea() {
        let groups = PurchaseGroups(purchases, areaID: kitchen, search: "", today: today)
        #expect(groups.endingSoon.map(\.name) == ["Tomorrow"])
        #expect(groups.covered.map(\.name) == ["Far"])
        #expect(groups.expired.isEmpty)
    }

    @Test
    func searchesWithoutAccentsOrCapitals() {
        var purchase = TestSupport.purchase("Máquina de café")
        purchase.serialNumber = "SN-42"
        for search in ["maquina", "CAFÉ", " cafe ", "sn-42"] {
            #expect(!PurchaseGroups([purchase], areaID: nil, search: search, today: today).isEmpty)
        }
        #expect(PurchaseGroups([purchase], areaID: nil, search: "tea", today: today).isEmpty)
    }
}
