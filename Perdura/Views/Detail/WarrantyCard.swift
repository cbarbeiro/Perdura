import SwiftUI

/// The warranty at a glance: where it stands, and how much of it has passed.
struct WarrantyCard: View {
    let purchase: Purchase
    let today: Day

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            WarrantyLabel(status: purchase.status(on: today))
                .font(.title3)
                .bold()
            if let end = purchase.warrantyEnd {
                ProgressView(value: elapsed(until: end)) {
                    Text("Time passed")
                } currentValueLabel: {
                    HStack {
                        Text(purchase.warrantyStart.date(), format: Theme.dateFormat)
                        Spacer()
                        Text(end.date(), format: Theme.dateFormat)
                    }
                }
                .font(.footnote)
            }
        }
        .padding(.vertical, Theme.smallSpacing)
    }

    /// The share of the warranty that has passed, from 0 to 1.
    private func elapsed(until end: Day) -> Double {
        let start = purchase.warrantyStart
        let length = start.days(until: end)
        guard length > 0 else { return 1 }
        return min(max(Double(start.days(until: today)) / Double(length), 0), 1)
    }
}
