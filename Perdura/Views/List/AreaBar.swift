import SwiftUI

/// The row of areas above the list: one press shows a single area, "All" shows everything.
struct AreaBar: View {
    let areas: [Area]
    @Binding var selection: UUID?

    var body: some View {
        ScrollView(.horizontal) {
            HStack {
                AreaChip(isSelected: selection == nil, select: { selection = nil }) {
                    Text("All")
                }
                ForEach(areas) { area in
                    AreaChip(isSelected: selection == area.id, select: { selection = area.id }) {
                        Label(area.name, systemImage: area.symbol.rawValue)
                            .labelStyle(.compact)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        // The bar is as wide as the screen, so that the areas slide out at its very edge.
        .contentMargins(.horizontal, Theme.screenMargin, for: .scrollContent)
    }
}
