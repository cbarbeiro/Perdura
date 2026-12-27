import SwiftUI

/// A tile that starts one of the ways in: its symbol over its words.
struct CaptureTileStyle: ButtonStyle {
    let isMain: Bool

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(CaptureTileLabelStyle(isMain: isMain))
            .multilineTextAlignment(.center)
            .padding(Theme.spacing)
            // Two small tiles side by side keep their symbols level, however many lines each has.
            .frame(
                maxWidth: .infinity, minHeight: isMain ? Theme.captureHeight : nil, maxHeight: .infinity,
                alignment: isMain ? .center : .top
            )
            .background(isMain ? Color.accentSoft : Color.surface, in: .rect(cornerRadius: Theme.cardRadius))
            .contentShape(.rect)
            .opacity(isEnabled ? (configuration.isPressed ? Theme.pressedOpacity : 1) : Theme.disabledOpacity)
            .animation(Theme.pressAnimation, value: configuration.isPressed)
    }
}
