import SwiftUI

/// The one main button of a screen, as wide as the space it has.
struct FilledButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.compact)
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Theme.cardPadding)
            .padding(.vertical, Theme.compactSpacing)
            .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
            .foregroundStyle(isEnabled ? Color.white : Color.quiet)
            .background(
                isEnabled ? Theme.buttonFill : Color.accentSoft, in: .rect(cornerRadius: Theme.buttonHeight / 2)
            )
            .contentShape(.rect)
            .opacity(configuration.isPressed ? Theme.pressedOpacity : 1)
            .animation(Theme.pressAnimation, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == FilledButtonStyle {
    static var filled: FilledButtonStyle { FilledButtonStyle() }
}
