import SwiftUI

/// One group of the list, under its title; nothing at all when it has no purchases.
struct PurchaseSection: View {
    let title: LocalizedStringResource
    let purchases: [Purchase]
    let library: Library
    let today: Day

    var body: some View {
        if !purchases.isEmpty {
            SectionTitle(title)
                .padding(.top, Theme.spacing)
                .cardRow()
            ForEach(purchases) { purchase in
                NavigationLink(value: purchase.id) {
                    PurchaseRow(
                        purchase: purchase,
                        symbol: library.area(purchase.areaID)?.symbol ?? .tag,
                        photo: purchase.photoIDs.first.map { .file(library.files.photoURL($0)) },
                        today: today
                    )
                }
                .cardRow()
            }
        }
    }
}
