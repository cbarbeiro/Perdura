import SwiftUI

/// The first thing a new user sees.
///
/// A row of the list, so that it scrolls with large text. The system's own empty view does not fit
/// there: inside a row it stretches its button to the bottom of the screen.
struct EmptyLibraryView: View {
    let add: () -> Void

    var body: some View {
        VStack(spacing: Theme.spacing) {
            Image(systemName: "receipt")
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Your receipts, always at hand")
                .font(.title2)
                .bold()
            Text("Photograph the receipt of something with a warranty. Perdura keeps it on this iPhone and reminds you before the warranty ends.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Add a purchase", systemImage: "plus", action: add)
                .labelStyle(.compact)
                .buttonStyle(.borderedProminent)
                .tint(Theme.buttonFill)
                .padding(.top, Theme.smallSpacing)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.largeSpacing)
    }
}
