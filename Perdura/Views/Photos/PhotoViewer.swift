import SwiftUI

/// A receipt's photo on the whole screen, to read its small print or to show or send it to a shop.
struct PhotoViewer: View {
    let url: URL
    let title: String

    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var hasFailed = false

    var body: some View {
        NavigationStack {
            ZStack {
                if let image {
                    ZoomableImage(image: image)
                        .ignoresSafeArea()
                        .accessibilityLabel("Photo of the receipt")
                } else if hasFailed {
                    QuietMessage(
                        title: "This photo could not be opened",
                        detail: "If you still have the receipt, edit the purchase and add a new photo.",
                        symbol: "exclamationmark.triangle"
                    )
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.canvas)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", action: close)
                }
                if image != nil {
                    ToolbarItem(placement: .primaryAction) {
                        ShareLink(item: SharedReceipt(url: url, title: title), preview: SharePreview(title))
                    }
                }
            }
        }
        .task {
            image = await ReceiptImage.load(url, longestSide: Theme.fullPixels)
            hasFailed = image == nil
        }
    }

    private func close() {
        dismiss()
    }
}
