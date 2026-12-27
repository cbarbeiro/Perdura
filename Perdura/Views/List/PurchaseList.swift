import SwiftUI

/// The app's main screen: every purchase, with the warranty that ends next first.
struct PurchaseList: View {
    let library: Library
    let hasNoPasscode: Bool

    @Environment(\.scenePhase) private var scenePhase

    @State private var search: String
    @State private var areaID: UUID?
    @State private var today = Day(.now)
    @State private var newPurchase: PurchaseDraft?
    @State private var isShowingSettings = false

    /// Opens the list, already searching or showing one area if asked to.
    init(library: Library, hasNoPasscode: Bool, search: String = "", areaID: UUID? = nil) {
        self.library = library
        self.hasNoPasscode = hasNoPasscode
        _search = State(initialValue: search)
        _areaID = State(initialValue: areaID)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if library.purchases.isEmpty {
                    EmptyLibraryView(hasNoPasscode: hasNoPasscode, add: add)
                } else {
                    FilledLibraryView(
                        library: library, hasNoPasscode: hasNoPasscode, today: today,
                        search: $search, areaID: $areaID, add: add
                    )
                }
            }
            .navigationTitle("Perdura")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { id in
                PurchaseDetail(library: library, purchaseID: id, today: today)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape", action: showSettings)
                }
            }
        }
        .sheet(item: $newPurchase) { draft in
            PurchaseForm(library: library, draft: draft)
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView(library: library)
        }
        .sensoryFeedback(.success, trigger: library.purchases.count) { old, new in new > old }
        .onChange(of: scenePhase) {
            // The app can stay open past midnight.
            today = Day(.now)
        }
        .onChange(of: library.areas) {
            if library.area(areaID) == nil { areaID = nil }
        }
        .onChange(of: library.purchases.isEmpty) {
            // An empty library shows neither the search field nor the areas, so nothing could undo them.
            if library.purchases.isEmpty { (search, areaID) = ("", nil) }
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
