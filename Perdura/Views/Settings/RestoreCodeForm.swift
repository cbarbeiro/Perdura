import SwiftUI

/// Asks for the code of a backup that this iPhone's own code does not open.
struct RestoreCodeForm: View {
    let model: BackupModel

    @Environment(\.dismiss) private var dismiss
    @State private var typed = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Recovery code", text: $typed, axis: .vertical)
                        .font(.body.monospaced())
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    if let problem = model.codeProblem {
                        Label {
                            Text(problem)
                        } icon: {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(.danger)
                        }
                        .labelStyle(.row)
                        .foregroundStyle(.danger)
                    }
                    if model.isWorking {
                        ProgressView()
                    }
                } footer: {
                    Text("The code you saved when this backup was made.")
                        .foregroundStyle(.quiet)
                }
                .listRowBackground(Color.surface)
            }
            .paperForm()
            .navigationTitle("Open the backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                        .disabled(model.isWorking)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Open", systemImage: "checkmark", action: open)
                        .tint(Theme.buttonFill)
                        .disabled(typed.trimmed.isEmpty || model.isWorking)
                }
            }
        }
        .interactiveDismissDisabled(model.isWorking)
    }

    private func close() {
        dismiss()
    }

    private func open() {
        Task { await model.open(typedCode: typed) }
    }
}
