import SwiftUI

/// One purchase: its warranty first, then the receipt and the rest.
struct PurchaseDetail: View {
    let library: Library
    let purchaseID: UUID
    let today: Day

    var body: some View {
        // The purchase is looked up each time, so that an edit shows at once.
        if let purchase = library.purchase(purchaseID) {
            PurchaseDetailContent(library: library, purchase: purchase, today: today)
        } else {
            Color.clear
        }
    }
}
