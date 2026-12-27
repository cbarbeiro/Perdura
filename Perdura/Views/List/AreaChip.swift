import SwiftUI

/// One choice in the row of areas.
struct AreaChip<Content: View>: View {
    let isSelected: Bool
    let select: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: select) {
            content
                .font(.subheadline)
                .padding(.horizontal, Theme.cardPadding)
                .padding(.vertical, Theme.compactSpacing)
                .frame(minHeight: Theme.touchSide, maxHeight: .infinity)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .background(isSelected ? Color.slip : Color.surface, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
