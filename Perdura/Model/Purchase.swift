import Foundation

/// Something the user bought and wants to keep the proof of.
struct Purchase: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    var shop = ""
    /// In euros.
    var price: Decimal?
    var purchasedOn: Day
    /// The day it arrived, when that was not the day it was bought. The warranty counts from here.
    var deliveredOn: Day?
    var warranty = Warranty.months(Warranty.legalMonths)
    var areaID: UUID?
    var serialNumber = ""
    var notes = ""
    /// The invoice's own number, from its code or typed.
    var documentNumber = ""
    /// The invoice's unique code (ATCUD), only ever from its QR code.
    var atcud: String?
    /// The shop's tax number, from the invoice's code: it lets the app fill in the shop's name next
    /// time. The buyer's own number is never kept.
    var shopTaxID: String?
    var photoIDs: [UUID] = []
    var addedAt = Date.now

    /// The day the warranty counts from.
    var warrantyStart: Day {
        deliveredOn ?? purchasedOn
    }

    /// The last day covered, if there is a warranty.
    var warrantyEnd: Day? {
        warranty.end(from: warrantyStart)
    }

    /// Where the warranty stands on a day.
    func status(on today: Day) -> WarrantyStatus {
        WarrantyStatus(end: warrantyEnd, today: today)
    }

    /// Whether the purchase answers a search.
    func matches(_ search: String) -> Bool {
        [name, shop, notes, serialNumber, documentNumber, atcud ?? ""].contains { $0.localizedStandardContains(search) }
    }
}
