import SwiftUI

/// The ways to bring the receipt in: the quickest one large, the others side by side under it.
struct CaptureButtons: View {
    let ways: [CaptureWay]
    let start: (CaptureWay) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: Theme.compactSpacing) {
            if let first = ways.first {
                button(for: first, isMain: true)
            }
            if ways.count > 1 {
                othersLayout {
                    ForEach(ways.dropFirst()) { way in
                        button(for: way, isMain: false)
                    }
                }
                // As tall as the taller of the two needs, and no more.
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var othersLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.compactSpacing))
            : AnyLayout(HStackLayout(spacing: Theme.compactSpacing))
    }

    private func button(for way: CaptureWay, isMain: Bool) -> some View {
        Button {
            start(way)
        } label: {
            Label { Text(way.title) } icon: { Image(systemName: way.symbol) }
        }
        .buttonStyle(CaptureTileStyle(isMain: isMain))
    }
}
