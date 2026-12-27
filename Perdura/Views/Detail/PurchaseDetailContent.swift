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
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.largeSpacing) {
                VStack(spacing: 0) {
                    LongName(name: purchase.name)
                    WarrantySlip(purchase: purchase, today: today)
                        .accessibilityElement(children: .combine)
                }
                VStack(spacing: Theme.compactSpacing) {
                    SectionTitle("Receipt")
                    ReceiptPhotos(files: library.files, purchase: purchase)
                }
                VStack(spacing: Theme.compactSpacing) {
                    SectionTitle("Details")
                    PurchaseLines(purchase: purchase, area: library.area(purchase.areaID))
                }
                if !purchase.notes.isEmpty {
                    VStack(spacing: Theme.compactSpacing) {
                        SectionTitle("Notes")
                        Text(purchase.notes)
                            .textSelection(.enabled)
                            .card()
                    }
                }
                Button("Delete this purchase", systemImage: "trash", role: .destructive, action: askToDelete)
                    .labelStyle(.compact)
                    .foregroundStyle(.danger)
                    .frame(maxWidth: .infinity, minHeight: Theme.touchSide)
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
            .padding(.horizontal, Theme.screenMargin)
            .padding(.vertical, Theme.compactSpacing)
        }
        .background(Color.canvas)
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
