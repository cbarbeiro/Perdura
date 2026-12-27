import SwiftUI

/// The list once there is something in it: the areas, the warranty that ends next on its slip, and
/// the others grouped by where they stand.
struct FilledLibraryView: View {
    let library: Library
    let hasNoPasscode: Bool
    let today: Day
    @Binding var search: String
    @Binding var areaID: UUID?
    let add: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let found = PurchaseGroups(library.purchases, areaID: areaID, search: search, today: today)
        // Who searches wants what they typed, not what ends next.
        let isSearching = !search.trimmed.isEmpty
        let listed = isSearching ? found : found.withoutNext

        List {
            if hasNoPasscode {
                PasscodeWarning()
                    .cardRow(below: Theme.spacing)
            }
            AreaBar(areas: library.areas, selection: $areaID)
                .cardRow(margin: 0, below: Theme.spacing)
            if !isSearching, !found.isEmpty {
                NextWarrantyRow(next: found.next, today: today)
                    .cardRow()
            }
            PurchaseSection(title: "Ending soon", purchases: listed.endingSoon, library: library, today: today)
            PurchaseSection(title: "Covered", purchases: listed.covered, library: library, today: today)
            PurchaseSection(title: "No warranty", purchases: listed.withoutWarranty, library: library, today: today)
            PurchaseSection(title: "Expired", purchases: listed.expired, library: library, today: today)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.canvas)
        .animation(reduceMotion ? nil : Theme.changeAnimation, value: areaID)
        .overlay {
            if found.isEmpty {
                if isSearching {
                    NothingFound(search: search)
                } else {
                    QuietMessage(
                        title: "Nothing in this area yet", detail: "What you add now goes into it.",
                        symbol: (library.area(areaID)?.symbol ?? .tag).rawValue
                    )
                }
            }
        }
        // The rows pass under the search bar. The usual soft edge lets large text show through it.
        .scrollEdgeEffectStyle(.hard, for: .bottom)
        .searchable(text: $search, prompt: "Name, shop or number")
        .toolbar {
            DefaultToolbarItem(kind: .search, placement: .bottomBar)
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button("Add a purchase", systemImage: "plus", action: add)
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.buttonFill)
            }
        }
    }
}
