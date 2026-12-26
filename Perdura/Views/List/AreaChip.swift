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
                .padding(.horizontal)
                .frame(minHeight: Theme.touchSide)
                .foregroundStyle(isSelected ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                .background(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.fill.secondary), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
