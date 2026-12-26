#if DEBUG
import UIKit

/// Made-up purchases for previews and tests. Not part of the released app.
@MainActor
enum SampleData {
    static let today = Day(.now)

    private static let starters = Area.starters()

    /// The starting areas. In Portuguese by name: a test runs in English, whatever a screen shows.
    static func areas(inPortuguese: Bool) -> [Area] {
        guard inPortuguese else { return starters }
        let names = ["Casa", "Cozinha", "Tecnologia", "Carro", "Crianças", "Trabalho"]
        return zip(starters, names).map { area, name in
            var area = area
            area.name = name
            return area
        }
    }

    static func purchases(inPortuguese: Bool) -> [Purchase] {
        func name(_ english: String, _ portuguese: String) -> String {
            inPortuguese ? portuguese : english
        }
        return [
            purchase(
                name("Dishwasher", "Máquina de lavar loiça"),
                shop: "Loja Exemplo", price: 549.90, monthsAgo: 35, daysAgo: 12, area: 1
            ),
            purchase(
                name("Headphones", "Auscultadores"),
                shop: "Som & Companhia", price: 129, monthsAgo: 5, daysAgo: 3, area: 2
            ),
            purchase(
                name("Child car seat", "Cadeira auto"),
                shop: "Bebé Feliz", price: 289.50, monthsAgo: 14, daysAgo: 20, area: 4
            ),
            purchase(
                name("Office chair", "Cadeira de escritório"),
                shop: "Móveis Aurora", price: 199, monthsAgo: 2, daysAgo: 8, area: 5
            ),
            purchase(
                name("Garden lamp", "Candeeiro de jardim"),
                shop: "Loja Exemplo", price: 24.20, monthsAgo: 1, daysAgo: 0, area: 0, warranty: .noWarranty
            ),
            purchase(
                name("Electric kettle", "Jarro elétrico"),
                shop: "Som & Companhia", price: 39.99, monthsAgo: 41, daysAgo: 5, area: 1
            ),
        ]
    }

    private static func purchase(
        _ name: String, shop: String, price: Decimal, monthsAgo: Int, daysAgo: Int, area: Int,
        warranty: Warranty = .months(Warranty.legalMonths)
    ) -> Purchase {
        let day = today.adding(months: -monthsAgo).adding(days: -daysAgo)
        return Purchase(
            name: name,
            shop: shop,
            price: price,
            purchasedOn: day,
            warranty: warranty,
            areaID: starters[area].id,
            documentNumber: "FR \(day.year)/\(100 + monthsAgo)",
            shopTaxID: "501234567"
        )
    }

    /// A picture of a made-up receipt for a purchase.
    static func receiptPhoto(for purchase: Purchase) -> Data {
        let total = Price.text(purchase.price ?? 0, locale: Locale(identifier: "pt-PT"))
        let size = CGSize(width: 600, height: 900)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.8) { context in
            UIColor(white: 0.97, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let lines = [
                purchase.shop.uppercased(), "Fatura-recibo", "", "1 x Artigo    \(total)", "", "TOTAL EUR     \(total)", "", "Obrigado",
            ]
            for (index, line) in lines.enumerated() {
                (line as NSString).draw(
                    at: CGPoint(x: 60, y: 80 + index * 80),
                    withAttributes: [.font: UIFont.monospacedSystemFont(ofSize: 34, weight: .medium)]
                )
            }
        }
    }
}

extension Library {
    /// A library of made-up purchases, in a temporary folder of its own.
    static func sample(inPortuguese: Bool = false) -> Library {
        let folder = URL.temporaryDirectory.appending(path: "Sample-\(UUID().uuidString)")
        let library = Library(files: LibraryFiles(directory: folder))
        library.load()
        for area in library.areas {
            try? library.deleteArea(area.id)
        }
        for area in SampleData.areas(inPortuguese: inPortuguese) {
            try? library.save(area)
        }
        for (index, purchase) in SampleData.purchases(inPortuguese: inPortuguese).enumerated() {
            try? library.save(purchase, adding: index.isMultiple(of: 2) ? [SampleData.receiptPhoto(for: purchase)] : [])
        }
        return library
    }
}
#endif
