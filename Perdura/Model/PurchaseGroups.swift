import Foundation

/// The purchases to show, sorted into the list's sections.
struct PurchaseGroups: Equatable, Sendable {
    private(set) var endingSoon: [Purchase] = []
    private(set) var covered: [Purchase] = []
    private(set) var withoutWarranty: [Purchase] = []
    private(set) var expired: [Purchase] = []

    /// Picks and sorts the purchases.
    ///
    /// - Parameters:
    ///   - purchases: Every purchase in the library.
    ///   - areaID: The area to show, or nothing for all of them.
    ///   - search: What the user typed in the search field.
    ///   - today: The day the warranties are judged on.
    init(_ purchases: [Purchase], areaID: UUID?, search: String, today: Day) {
        let search = search.trimmingCharacters(in: .whitespacesAndNewlines)
        for purchase in purchases {
            guard areaID == nil || purchase.areaID == areaID else { continue }
            guard search.isEmpty || purchase.matches(search) else { continue }
            switch purchase.status(on: today) {
            case .endingSoon: endingSoon.append(purchase)
            case .covered: covered.append(purchase)
            case .noWarranty: withoutWarranty.append(purchase)
            case .expired: expired.append(purchase)
            }
        }
        // What ends first comes first; what has ended, or never had a warranty, newest first.
        endingSoon.sort { Self.end($0) < Self.end($1) }
        covered.sort { Self.end($0) < Self.end($1) }
        withoutWarranty.sort { $0.purchasedOn > $1.purchasedOn }
        expired.sort { Self.end($0) > Self.end($1) }
    }

    var isEmpty: Bool {
        endingSoon.isEmpty && covered.isEmpty && withoutWarranty.isEmpty && expired.isEmpty
    }

    /// The purchase whose warranty ends next, if any is running.
    var next: Purchase? {
        endingSoon.first ?? covered.first
    }

    /// The same groups without the purchase whose warranty ends next, for the list below it.
    var withoutNext: PurchaseGroups {
        var others = self
        if others.endingSoon.isEmpty {
            others.covered = Array(covered.dropFirst())
        } else {
            others.endingSoon.removeFirst()
        }
        return others
    }

    private static func end(_ purchase: Purchase) -> Day {
        purchase.warrantyEnd ?? purchase.purchasedOn
    }
}
