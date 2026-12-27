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
/// that one would let long text run under its symbol. There the symbols get a column of their own.
struct RowLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        RowLabel(configuration: configuration)
    }

    private struct RowLabel: View {
        let configuration: Configuration

        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @Environment(\.isEnabled) private var isEnabled
        /// As wide as the widest symbol in use, the eye of "Show the recovery code".
        @ScaledMetric private var columnWidth = 26.0

        var body: some View {
            if dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .firstTextBaseline) {
                    configuration.icon
                        .foregroundStyle(.tint)
                        .frame(width: columnWidth)
                        .accessibilityHidden(true)
                    configuration.title
                }
                .opacity(isEnabled ? 1 : Theme.disabledOpacity)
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
