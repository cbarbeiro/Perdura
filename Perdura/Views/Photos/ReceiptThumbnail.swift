import SwiftUI

/// A receipt's photo, filling the frame it is given, or the area's symbol when there is none.
struct ReceiptThumbnail: View {
    let photo: PhotoSource?
    let symbol: AreaSymbol
    var pixels = Theme.thumbnailPixels

    @State private var image: UIImage?

    var body: some View {
        Rectangle()
            .fill(.fill.tertiary)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: symbol.rawValue)
                        .foregroundStyle(.secondary)
                }
            }
            .clipped()
            .task(id: photo?.id) {
                await load()
            }
    }

    private func load() async {
        image = switch photo {
        case .file(let url): await ReceiptImage.load(url, longestSide: pixels)
        case .memory(let photo): await ReceiptImage.load(photo.data, longestSide: pixels)
        case nil: nil
        }
    }
}
