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

    /// The share of the warranty that is left on a day, from 0 to 1.
    func shareLeft(on today: Day) -> Double {
        guard let warrantyEnd else { return 0 }
        let length = warrantyStart.days(until: warrantyEnd)
        guard length > 0 else { return 0 }
        return min(max(Double(today.days(until: warrantyEnd)) / Double(length), 0), 1)
    }

    /// Whether the purchase answers a search.
    func matches(_ search: String) -> Bool {
        [name, shop, notes, serialNumber, documentNumber, atcud ?? ""].contains { $0.localizedStandardContains(search) }
    }
}
