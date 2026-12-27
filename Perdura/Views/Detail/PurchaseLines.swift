import SwiftUI

/// Everything the app knows about a purchase, one line each; what was not filled in is left out.
struct PurchaseLines: View {
    let purchase: Purchase
    let area: Area?

    var body: some View {
        LinesCard {
            if let area {
                LabeledContent("Area") { Text(area.name) }
            }
            if !purchase.shop.isEmpty {
                LabeledContent("Shop") { Text(purchase.shop) }
            }
            if let price = purchase.price {
                LabeledContent("Price") { Text(price, format: .currency(code: Theme.currency)) }
            }
            LabeledContent("Bought on") { Text(purchase.purchasedOn.date(), format: Theme.dateFormat) }
            if let deliveredOn = purchase.deliveredOn {
                LabeledContent("Delivered on") { Text(deliveredOn.date(), format: Theme.dateFormat) }
            }
            if !purchase.serialNumber.isEmpty {
                LabeledContent("Serial number") { Text(purchase.serialNumber).textSelection(.enabled) }
            }
            if !purchase.documentNumber.isEmpty {
                LabeledContent("Invoice number") { Text(purchase.documentNumber).textSelection(.enabled) }
            }
            if let atcud = purchase.atcud {
                LabeledContent("ATCUD") { Text(atcud).textSelection(.enabled) }
            }
        }
    }
}
