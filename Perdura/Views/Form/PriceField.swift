import SwiftUI

/// The price, typed with a comma or a point.
struct PriceField: View {
    @Binding var text: String
    let isWrong: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            FormField(title: "Price", text: $text, unit: "€")
                .keyboardType(.decimalPad)
            if isWrong {
                Label("Type a price such as 24.20", systemImage: "exclamationmark.circle")
                    .labelStyle(.compact)
                    .font(.subheadline)
                    .foregroundStyle(.danger)
            }
        }
    }
}
