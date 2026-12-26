import SwiftUI

/// What the screen of one purchase shows.
struct PurchaseDetailContent: View {
    let library: Library
    let purchase: Purchase
    let today: Day

    @Environment(\.dismiss) private var dismiss
    @State private var draft: PurchaseDraft?
    @State private var isConfirmingDeletion = false
    @State private var problem: LocalizedStringResource?

    var body: some View {
        List {
            Section {
                WarrantyCard(purchase: purchase, today: today)
            }
            Section("Receipt") {
                ReceiptPhotos(files: library.files, purchase: purchase)
            }
            Section("Details") {
                if let area = library.area(purchase.areaID) {
                    LabeledContent("Area") { Text(area.name) }
                }
                if !purchase.shop.isEmpty {
                    LabeledContent("Shop") { Text(purchase.shop) }
                }
                if let price = purchase.price {
                    LabeledContent("Price") { Text(price, format: .currency(code: Theme.currency)) }
                }
                LabeledContent("Bought on") { Text(purchase.purchasedOn.date(), format: Theme.dateFormat) }
                if let deliveredOn = purchase.deliveredOn {
                    LabeledContent("Delivered on") { Text(deliveredOn.date(), format: Theme.dateFormat) }
                }
                if !purchase.serialNumber.isEmpty {
                    LabeledContent("Serial number") { Text(purchase.serialNumber).textSelection(.enabled) }
                }
                if !purchase.documentNumber.isEmpty {
                    LabeledContent("Invoice number") { Text(purchase.documentNumber).textSelection(.enabled) }
                }
                if let atcud = purchase.atcud {
                    LabeledContent("ATCUD") { Text(atcud).textSelection(.enabled) }
                }
            }
            if !purchase.notes.isEmpty {
                Section("Notes") {
                    Text(purchase.notes)
                        .textSelection(.enabled)
                }
            }
            Section {
                Button("Delete this purchase", systemImage: "trash", role: .destructive, action: askToDelete)
                    .labelStyle(.row)
                    .confirmationDialog(
                        "Delete this purchase and its photos?",
                        isPresented: $isConfirmingDeletion,
                        titleVisibility: .visible
                    ) {
                        Button("Delete", role: .destructive, action: delete)
                    } message: {
                        Text("This cannot be undone.")
                    }
            }
        }
        .navigationTitle(purchase.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit", systemImage: "pencil", action: edit)
            }
        }
        .sheet(item: $draft) { draft in
            PurchaseForm(library: library, draft: draft)
        }
        .problemAlert($problem)
    }

    private func edit() {
        draft = PurchaseDraft(library: library, editing: purchase)
    }

    private func askToDelete() {
        isConfirmingDeletion = true
    }

    private func delete() {
        do {
            try library.delete(purchase.id)
            dismiss()
        } catch {
            problem = "The purchase could not be deleted. Try again."
        }
    }
}

#if DEBUG
#Preview {
    let library = Library.sample()
    NavigationStack {
        PurchaseDetailContent(library: library, purchase: library.purchases[0], today: SampleData.today)
    }
}
#endif
