import SwiftUI

/// The receipt's photos; a press opens one on the whole screen.
struct ReceiptPhotos: View {
    let files: LibraryFiles
    let purchase: Purchase

    @State private var shown: PhotoSource?

    var body: some View {
        if purchase.photoIDs.isEmpty {
            Label("No photo yet. The shop can ask for the receipt, so add one.", systemImage: "exclamationmark.triangle")
                .labelStyle(.row)
                .foregroundStyle(.secondary)
        } else {
            ScrollView(.horizontal) {
                HStack {
                    ForEach(purchase.photoIDs.enumerated(), id: \.element) { index, id in
                        Button {
                            shown = .file(files.photoURL(id))
                        } label: {
                            ReceiptThumbnail(
                                photo: .file(files.photoURL(id)), symbol: .tag, pixels: Theme.detailPixels
                            )
                            .containerRelativeFrame(.horizontal) { width, _ in
                                purchase.photoIDs.count == 1 ? width : width * 0.7
                            }
                            .frame(height: Theme.detailPhotoHeight)
                            .clipShape(.rect(cornerRadius: Theme.cornerRadius))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Photo \(index + 1) of \(purchase.photoIDs.count)")
                    }
                }
            }
            .scrollIndicators(.hidden)
            .fullScreenCover(item: $shown) { photo in
                if case .file(let url) = photo {
                    PhotoViewer(url: url, title: purchase.name)
                }
            }
        }
    }
}
