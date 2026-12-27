import SwiftUI

/// A slip with one sentence, for when no warranty is running.
struct QuietSlip<Words: View>: View {
    let symbol: String
    @ViewBuilder let words: Words

    var body: some View {
        Label {
            words
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(.quiet)
        }
        .labelStyle(.compact)
        .font(.title3)
        .slip(.quietSlip)
    }
}
