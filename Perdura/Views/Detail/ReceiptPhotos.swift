import SwiftUI

/// The receipt's photos; a press opens one on the whole screen.
struct ReceiptPhotos: View {
    let files: LibraryFiles
    let purchase: Purchase

    @State private var shown: PhotoSource?

    /// How much of the width each photo takes when there are more, so that the next one shows.
    private static let shareOfWidth = 0.7

    var body: some View {
        if purchase.photoIDs.isEmpty {
            Label {
                Text("No photo yet. The shop can ask for the receipt, so add one.")
            } icon: {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.warning)
            }
            .labelStyle(.compact)
            .card()
        } else {
            ScrollView(.horizontal) {
                HStack(spacing: Theme.compactSpacing) {
                    ForEach(purchase.photoIDs.enumerated(), id: \.element) { index, id in
                        Button {
                            shown = .file(files.photoURL(id))
                        } label: {
                            ReceiptThumbnail(
                                photo: .file(files.photoURL(id)), symbol: .tag, pixels: Theme.detailPixels
                            )
                            .containerRelativeFrame(.horizontal) { width, _ in
                                purchase.photoIDs.count == 1 ? width : width * Self.shareOfWidth
                            }
                            .frame(height: Theme.detailPhotoHeight)
                            // Torn, because the photo goes on below: a press shows all of it.
                            .clipShape(TornSlip())
                            // White paper would be lost on the light canvas, and its torn edge with it.
                            .overlay {
                                TornSlip().stroke(Color.quiet.opacity(Theme.paperEdgeOpacity))
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Photo \(index + 1) of \(purchase.photoIDs.count)")
                    }
                }
            }
            .scrollIndicators(.hidden)
            // The photos run to the edge of the screen, not to a line before it.
            .scrollClipDisabled()
            .fullScreenCover(item: $shown) { photo in
                if case .file(let url) = photo {
                    PhotoViewer(url: url, title: purchase.name)
                }
            }
        }
    }
}
