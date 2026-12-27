import SwiftUI

/// The first thing a new user sees: the logo's receipt, what the app does and how to start.
struct EmptyLibraryView: View {
    let hasNoPasscode: Bool
    let add: () -> Void

    var body: some View {
        MessageScreen {
            ReceiptMark()
                .fill(.tint)
        } words: {
            Text("Your receipts, always at hand")
                .font(.title2)
                .fontWeight(.semibold)
                .accessibilityAddTraits(.isHeader)
            Text("Photograph the receipt of something with a warranty. Perdura keeps it on this iPhone and reminds you before the warranty ends.")
                .foregroundStyle(.quiet)
            if hasNoPasscode {
                PasscodeWarning()
                    .padding(.top, Theme.cardPadding)
            }
        } actions: {
            Button("Add a purchase", systemImage: "plus", action: add)
                .buttonStyle(.filled)
        }
    }
}
