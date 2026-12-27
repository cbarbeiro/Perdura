import SwiftUI

/// The time a warranty has left, with the words beside it, or under it when they need the width.
struct RowStrip<Words: View>: View {
    let left: Double
    let colour: Color
    @ViewBuilder let words: Words

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        layout {
            TimeStrip(left: left, height: Theme.rowStripHeight, colour: colour, track: .accentSoft)
                .accessibilityHidden(true)
            words
                .monospacedDigit()
                .layoutPriority(1)
        }
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.compactSpacing))
            : AnyLayout(HStackLayout(spacing: Theme.spacing))
    }
}
