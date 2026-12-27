import SwiftUI

/// Shown when the stored receipts cannot be opened. Nothing is written until they can, unless the
/// user puts a backup in their place.
struct LibraryFailureView: View {
    let library: Library
    let failure: Library.Failure

    @State private var isRestoring = false

    var body: some View {
        MessageScreen(drawingHeight: Theme.symbolHeight) {
            Image(systemName: "exclamationmark.triangle")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.warning)
        } words: {
            Text("Your receipts could not be opened")
                .font(.title2)
                .fontWeight(.semibold)
                .accessibilityAddTraits(.isHeader)
            VStack {
                switch failure {
                case .unreadable:
                    Text("They are still on this iPhone. Try again; if it keeps failing, restart the iPhone.")
                case .newerVersion:
                    Text("They were saved by a newer version of Perdura. Update the app to open them.")
                }
            }
            .foregroundStyle(.quiet)
        } actions: {
            // Only an update opens receipts from a newer version, so no button could help there.
            if failure == .unreadable {
                Button("Try again", action: library.load)
                    .buttonStyle(.filled)
                Button("Restore a backup", action: showRestore)
                    .frame(minHeight: Theme.touchSide)
                    .sheet(isPresented: $isRestoring) {
                        NavigationStack {
                            BackupView(library: library, hasCloseButton: true)
                        }
                    }
            }
        }
    }

    private func showRestore() {
        isRestoring = true
    }
}

#if DEBUG
#Preview {
    LibraryFailureView(library: .sample(), failure: .unreadable)
}
#endif
