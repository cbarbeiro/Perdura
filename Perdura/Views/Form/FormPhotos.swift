import SwiftUI

/// The photos in the form, each with a button to remove it.
struct FormPhotos: View {
    let draft: PurchaseDraft

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Theme.spacing) {
                ForEach(draft.photos.enumerated(), id: \.element.id) { index, photo in
                    ReceiptThumbnail(photo: photo, symbol: .tag)
                        .frame(width: Theme.formPhotoSide, height: Theme.formPhotoSide)
                        .clipShape(.rect(cornerRadius: Theme.cornerRadius))
                        .accessibilityElement()
                        .accessibilityLabel("Photo \(index + 1) of \(draft.photoCount)")
                        .overlay(alignment: .topTrailing) {
                            Button("Remove photo \(index + 1)", systemImage: "xmark.circle.fill") {
                                draft.remove(photo)
                            }
                            .labelStyle(.iconOnly)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.6))
                            .font(.title2)
                            .frame(width: Theme.touchSide, height: Theme.touchSide)
                            .contentShape(.rect)
                            .buttonStyle(.plain)
                        }
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}
