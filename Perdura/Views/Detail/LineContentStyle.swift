import SwiftUI

/// A title with its value at the other side, or under it when the two do not fit on one line.
struct LineContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.cardPadding) {
                configuration.label
                    .foregroundStyle(.quiet)
                Spacer(minLength: 0)
                configuration.content
            }
            VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                configuration.label
                    .foregroundStyle(.quiet)
                configuration.content
            }
        }
    }
}

extension LabeledContentStyle where Self == LineContentStyle {
    static var line: LineContentStyle { LineContentStyle() }
}
