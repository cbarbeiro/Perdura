import SwiftUI

/// The form for a new purchase, or for changing a saved one.
struct PurchaseForm: View {
    let library: Library
    @Bindable var draft: PurchaseDraft

    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingDiscard = false

    var body: some View {
        NavigationStack {
            Form {
                CaptureSection(draft: draft)
                Section("Purchase") {
                    TextField("What did you buy?", text: $draft.name)
                    TextField("Shop", text: $draft.shop)
                        .textContentType(.organizationName)
                    Picker("Area", selection: $draft.areaID) {
                        Text("None").tag(UUID?.none)
                        ForEach(library.areas) { area in
                            Label(area.name, systemImage: area.symbol.rawValue).tag(Optional(area.id))
                        }
                    }
                    PriceField(text: $draft.priceText, isWrong: draft.isPriceWrong)
                }
                WarrantySection(draft: draft)
                Section("More details") {
                    TextField("Serial number", text: $draft.serialNumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    TextField("Invoice number", text: $draft.documentNumber)
                        .autocorrectionDisabled()
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(draft.isNew ? "New purchase" : "Edit purchase")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                        .confirmationDialog(
                            "Discard what you filled in?",
                            isPresented: $isConfirmingDiscard,
                            titleVisibility: .visible
                        ) {
                            Button("Discard", role: .destructive, action: close)
                        }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .tint(Theme.buttonFill)
                        .disabled(!draft.canSave)
                }
            }
        }
        .interactiveDismissDisabled(draft.hasChanges)
        .problemAlert($draft.problem)
    }

    private func cancel() {
        if draft.hasChanges {
            isConfirmingDiscard = true
        } else {
            dismiss()
        }
    }

    private func close() {
        dismiss()
    }

    private func save() {
        if draft.save() {
            dismiss()
        }
    }
}

#if DEBUG
#Preview {
    let library = Library.sample()
    PurchaseForm(library: library, draft: PurchaseDraft(library: library, areaID: nil))
}
#endif
