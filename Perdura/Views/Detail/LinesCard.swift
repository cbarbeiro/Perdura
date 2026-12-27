import SwiftUI

/// A card of titles and values, with a thin line between them.
struct LinesCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            Group(subviews: content) { lines in
                ForEach(lines) { line in
                    line
                    if line.id != lines.last?.id {
                        Divider()
                    }
                }
            }
        }
        .labeledContentStyle(.line)
        .card()
    }
}
