import SwiftUI

/// A label with its symbol close to the words.
///
/// In a list, the standard style gives every symbol a wide column of its own and lets long text run
/// under it. That suits a row that is only a label, not one inside a row or a button.
struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline) {
            configuration.icon
                .accessibilityHidden(true)
            configuration.title
        }
    }
}

/// A label that is a whole row of a list: the standard style, except at the largest text sizes, where
/// that one would let long text run under its symbol.
struct RowLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        RowLabel(configuration: configuration)
    }

    private struct RowLabel: View {
        let configuration: Configuration

        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            if dynamicTypeSize.isAccessibilitySize {
                Label(configuration).labelStyle(.compact)
            } else {
                // Disabled, the standard label only turns black, which reads as available.
                Label(configuration)
                    .opacity(isEnabled ? 1 : Theme.disabledOpacity)
            }
        }
    }
}

extension LabelStyle where Self == CompactLabelStyle {
    static var compact: CompactLabelStyle { CompactLabelStyle() }
}

extension LabelStyle where Self == RowLabelStyle {
    static var row: RowLabelStyle { RowLabelStyle() }
}
