import SwiftUI

/// A purchase's whole name, only when the title bar has no room for it.
struct LongName: View {
    let name: String

    /// What the title bar keeps free at each side of the title, for its buttons.
    private static let barSide = Theme.touchSide + Theme.compactSpacing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            // Nothing to see: it only measures whether the name fits in the bar.
            Text(name)
                .font(.headline)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, Self.barSide)
                .frame(height: 0)
                .hidden()
            Text(name)
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, Theme.cardPadding)
        }
    }
}
