import SwiftUI

/// The live camera, looking for an invoice's QR code.
struct CodeScannerScreen: View {
    let found: (FiscalCode) -> Void

    @Environment(\.dismiss) private var dismiss
    /// Whether the camera has seen a QR code that is not an invoice's.
    @State private var hasSeenAnotherCode = false
    @State private var hasFailed = false
    @State private var findCount = 0

    var body: some View {
        NavigationStack {
            ZStack {
                if hasFailed {
                    QuietMessage(
                        title: "The camera is not available",
                        detail: "Close this screen and photograph the receipt, or type the details.",
                        symbol: "exclamationmark.triangle"
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.canvas)
                } else {
                    CodeScanner(read: read, failed: fail)
                        .ignoresSafeArea()
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !hasFailed {
                    Text(hint)
                        .multilineTextAlignment(.center)
                        .padding(Theme.cardPadding)
                        .frame(maxWidth: .infinity)
                        .background(.regularMaterial, in: .rect(cornerRadius: Theme.cardRadius))
                        .padding(Theme.screenMargin)
                }
            }
            .navigationTitle("Invoice code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
            }
        }
        .sensoryFeedback(.success, trigger: findCount)
    }

    private var hint: LocalizedStringResource {
        hasSeenAnotherCode
            ? "That is not the code of a Portuguese invoice. Look for the QR code near the total."
            : "Point the camera at the QR code on the invoice."
    }

    private func read(_ payload: String) {
        guard findCount == 0 else { return }
        if let code = FiscalCode(payload: payload) {
            findCount += 1
            found(code)
            dismiss()
        } else {
            hasSeenAnotherCode = true
        }
    }

    private func fail() {
        hasFailed = true
    }

    private func close() {
        dismiss()
    }
}
