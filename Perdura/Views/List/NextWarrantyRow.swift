import SwiftUI

/// The first thing in the list: the purchase whose warranty ends next, on its slip, or a quiet one
/// when no warranty is running.
struct NextWarrantyRow: View {
    let next: Purchase?
    let today: Day

    var body: some View {
        if let next {
            NavigationLink(value: next.id) {
                WarrantySlip(purchase: next, today: today, isNextInList: true)
                    .accessibilityElement(children: .combine)
            }
        } else {
            QuietSlip(symbol: "shield.slash") {
                Text("Nothing under warranty")
            }
        }
    }
}
