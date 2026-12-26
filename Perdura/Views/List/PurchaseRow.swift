import SwiftUI

/// One purchase in the list: its photo, what it is and where its warranty stands.
struct PurchaseRow: View {
    let purchase: Purchase
    let symbol: AreaSymbol
    let photo: PhotoSource?
    let today: Day

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: Theme.spacing) {
            // At the largest text sizes the words need the whole width.
            if !dynamicTypeSize.isAccessibilitySize {
                ReceiptThumbnail(photo: photo, symbol: symbol)
                    .frame(width: Theme.rowPhotoSide, height: Theme.rowPhotoSide)
                    .clipShape(.rect(cornerRadius: Theme.cornerRadius))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                Text(purchase.name)
                    .font(.headline)
                if !summary.isEmpty {
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                WarrantyLabel(status: purchase.status(on: today))
                    .font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The shop and the price, whichever there are.
    private var summary: String {
        let price = purchase.price?.formatted(.currency(code: Theme.currency).locale(locale))
        return [purchase.shop, price ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
