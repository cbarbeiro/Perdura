import Foundation

/// A part of the user's life that purchases are filed under, such as the kitchen or the car.
struct Area: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    /// The stored name of its symbol; read it through `symbol`.
    private var symbolName: String

    init(name: String, symbol: AreaSymbol) {
        self.name = name
        symbolName = symbol.rawValue
    }

    /// The symbol, or a plain tag when a later version stored one this version does not know.
    var symbol: AreaSymbol {
        get { AreaSymbol(rawValue: symbolName) ?? .tag }
        set { symbolName = newValue.rawValue }
    }

    /// The areas a new library starts with, named in the iPhone's language.
    static func starters() -> [Area] {
        [
            Area(name: String(localized: "Home"), symbol: .house),
            Area(name: String(localized: "Kitchen"), symbol: .kitchen),
            Area(name: String(localized: "Technology"), symbol: .computer),
            Area(name: String(localized: "Car"), symbol: .car),
            Area(name: String(localized: "Children"), symbol: .children),
            Area(name: String(localized: "Work"), symbol: .work),
        ]
    }
}
