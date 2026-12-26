import SwiftUI

/// The app's main screen: every purchase, grouped by where its warranty stands.
struct PurchaseList: View {
    let library: Library
    let hasNoPasscode: Bool

    @Environment(\.scenePhase) private var scenePhase

    @State private var search = ""
    @State private var areaID: UUID?
    @State private var today = Day(.now)
    @State private var newPurchase: PurchaseDraft?
    @State private var isShowingSettings = false

    var body: some View {
        let groups = PurchaseGroups(library.purchases, areaID: areaID, search: search, today: today)

        NavigationStack {
            List {
                if hasNoPasscode {
                    Section {
                        Label(
                            "This iPhone has no passcode, so anyone holding it can open your receipts. Set one in Settings.",
                            systemImage: "lock.open.trianglebadge.exclamationmark"
                        )
                        .labelStyle(.row)
                    }
                }
                if library.purchases.isEmpty {
                    // A row, not an overlay: with large text it would cover the warning above.
                    Section {
                        EmptyLibraryView(add: add)
                            .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        AreaBar(areas: library.areas, selection: $areaID)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                    .listSectionMargins(.horizontal, 0)
                    .listSectionSeparator(.hidden)
                }
                PurchaseSection(title: "Ending soon", purchases: groups.endingSoon, library: library, today: today)
                PurchaseSection(title: "Covered", purchases: groups.covered, library: library, today: today)
                PurchaseSection(title: "No warranty", purchases: groups.withoutWarranty, library: library, today: today)
                PurchaseSection(title: "Expired", purchases: groups.expired, library: library, today: today)
            }
            .listSectionSpacing(.compact)
            .overlay {
                if !library.purchases.isEmpty, groups.isEmpty {
                    if search.isEmpty {
                        ContentUnavailableView("Nothing in this area yet", systemImage: "tray")
                    } else {
                        ContentUnavailableView.search
                    }
                }
            }
            .navigationTitle("Perdura")
            .searchable(text: $search, prompt: "Name, shop or number")
            .navigationDestination(for: UUID.self) { id in
                PurchaseDetail(library: library, purchaseID: id, today: today)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape", action: showSettings)
                }
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) {
                    Button("Add a purchase", systemImage: "plus", action: add)
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.buttonFill)
                }
            }
        }
        .sheet(item: $newPurchase) { draft in
            PurchaseForm(library: library, draft: draft)
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView(library: library)
        }
        .onChange(of: scenePhase) {
            // The app can stay open past midnight.
            today = Day(.now)
        }
        .onChange(of: library.areas) {
            if library.area(areaID) == nil { areaID = nil }
        }
    }

    private func add() {
        newPurchase = PurchaseDraft(library: library, areaID: areaID)
    }

    private func showSettings() {
        isShowingSettings = true
    }
}

#if DEBUG
#Preview {
    PurchaseList(library: .sample(), hasNoPasscode: false)
}
#endif
