import SwiftUI

extension View {
    /// Makes the view a row of a plain list that draws itself: no background, line or arrow from the
    /// system, and the screen's own margin. What is not part of the cards below asks for more space
    /// under it.
    func cardRow(margin: Double = Theme.screenMargin, below: Double = Theme.smallSpacing) -> some View {
        listRowInsets(EdgeInsets(top: Theme.smallSpacing, leading: margin, bottom: below, trailing: margin))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .navigationLinkIndicatorVisibility(.hidden)
    }
}
