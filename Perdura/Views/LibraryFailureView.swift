import SwiftUI

/// Shown when the stored receipts cannot be opened. Nothing is written until they can, unless the
/// user puts a backup in their place.
struct LibraryFailureView: View {
    let library: Library
    let failure: Library.Failure

    @State private var isRestoring = false

    var body: some View {
        ContentUnavailableView {
            Label("Your receipts could not be opened", systemImage: "exclamationmark.triangle")
        } description: {
            switch failure {
            case .unreadable:
                Text("They are still on this iPhone. Try again; if it keeps failing, restart the iPhone.")
            case .newerVersion:
                Text("They were saved by a newer version of Perdura. Update the app to open them.")
            }
        } actions: {
            Button("Try again", action: library.load)
                .buttonStyle(.borderedProminent)
                .tint(Theme.buttonFill)
            if failure == .unreadable {
                Button("Restore a backup", action: showRestore)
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
