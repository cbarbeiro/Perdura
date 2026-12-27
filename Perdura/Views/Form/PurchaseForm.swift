import SwiftUI

/// The form for a new purchase, or for changing a saved one.
struct PurchaseForm: View {
    let library: Library
    @Bindable var draft: PurchaseDraft
    /// The ways in to offer: the ones this device has, except in a picture for the tests.
    var ways = CaptureWay.available

    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingDiscard = false

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    CaptureSection(draft: draft, ways: ways)
                    Section {
                        NameField(text: $draft.name)
                        FormField(title: "Shop", text: $draft.shop)
                            .textContentType(.organizationName)
                        AreaPicker(areas: library.areas, selection: $draft.areaID)
                        PriceField(text: $draft.priceText, isWrong: draft.isPriceWrong)
                    } header: {
                        Text("Purchase")
                    } footer: {
                        if draft.name.trimmed.isEmpty {
                            Text("Give it a name to save it.")
                                .foregroundStyle(.quiet)
                        }
                    }
                    WarrantySection(draft: draft)
                    Section("More details") {
                        FormField(title: "Serial number", text: $draft.serialNumber)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        FormField(title: "Invoice number", text: $draft.documentNumber)
                            .autocorrectionDisabled()
                        TextField("Notes", text: $draft.notes, axis: .vertical)
                    }
                }
                .listRowBackground(Color.surface)
            }
            .paperForm()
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
