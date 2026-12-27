import SwiftUI

/// What stands where there is nothing to show: a symbol, what happened, and what can be done.
///
/// The system has such a view of its own, but its greys are too faint on the app's canvas and its
/// title is heavier than anything else in the app.
struct QuietMessage: View {
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    let symbol: String

    var body: some View {
        VStack(spacing: Theme.compactSpacing) {
            Image(systemName: symbol)
                .resizable()
                .scaledToFit()
                .symbolRenderingMode(.monochrome)
                .frame(height: Theme.symbolHeight)
                .foregroundStyle(.quiet)
                .padding(.bottom, Theme.compactSpacing)
                .accessibilityHidden(true)
            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .foregroundStyle(.quiet)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: Theme.messageWidth)
        .padding(Theme.screenMargin)
    }
}
