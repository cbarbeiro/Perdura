import SwiftUI

/// The price, typed with a comma or a point.
struct PriceField: View {
    @Binding var text: String
    let isWrong: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                TextField("Price", text: $text)
                    .keyboardType(.decimalPad)
                Text(verbatim: "€")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            if isWrong {
                Label("Type a price such as 24.20", systemImage: "exclamationmark.circle")
                    .labelStyle(.compact)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }
}
