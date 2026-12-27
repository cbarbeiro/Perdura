import SwiftUI

/// A label with its symbol over its words, larger on the main tile.
struct CaptureTileLabelStyle: LabelStyle {
    let isMain: Bool

    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: Theme.compactSpacing) {
            configuration.icon
                .font(isMain ? .largeTitle : .title3)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            configuration.title
                .font(isMain ? .headline : .subheadline)
                .foregroundStyle(Color.primary)
        }
    }
}
