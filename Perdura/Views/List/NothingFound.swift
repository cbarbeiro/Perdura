import SwiftUI

/// What the list shows when nothing matches the search.
struct NothingFound: View {
    let search: String

    var body: some View {
        QuietMessage(
            title: "No result for “\(search.trimmed)”", detail: "Check the spelling or try another word.",
            symbol: "magnifyingglass"
        )
    }
}
