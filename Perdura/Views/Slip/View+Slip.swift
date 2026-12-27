import SwiftUI

extension View {
    /// Prints the view on a slip as wide as the space it has. The torn edge gets room of its own.
    func slip(_ colour: Color, inset: Double = Theme.cardPadding) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, inset)
            .padding(.vertical, Theme.cardPadding)
            .padding(.bottom, Theme.tearDepth)
            .background(colour, in: TornSlip())
    }

    /// Puts the view on a card as wide as the space it has.
    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.cardPadding)
            .background(.surface, in: .rect(cornerRadius: Theme.cardRadius))
    }

    /// Gives a form or a list of settings the app's own canvas and headings.
    func paperForm() -> some View {
        scrollContentBackground(.hidden)
            .background(Color.canvas)
            .headerProminence(.increased)
    }
}
