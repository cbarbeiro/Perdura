import SwiftUI
import UniformTypeIdentifiers

/// Makes an encrypted backup in a file of the user's, and restores one.
struct BackupView: View {
    /// Whether the screen stands on its own, with no other to go back to.
    private let hasCloseButton: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var model: BackupModel
    @State private var isPickingFile = false

    init(library: Library, hasCloseButton: Bool = false) {
        self.hasCloseButton = hasCloseButton
        _model = State(initialValue: BackupModel(library: library))
    }

    var body: some View {
        Form {
            // Without an open library there is nothing to back up, only something to restore.
            if model.canMakeBackup {
                RecoveryCodeSection(model: model)
                Section {
                    Button("Make a backup", systemImage: "square.and.arrow.up", action: makeBackup)
                        .labelStyle(.row)
                        .disabled(!model.hasSavedCode)
                        .fileMover(
                            isPresented: $model.isChoosingPlace, file: model.finishedFile,
                            onCompletion: model.finishBackup, onCancellation: model.cleanUp
                        )
                    if let lastBackup = model.lastBackup {
                        LabeledContent("Last backup") { Text(lastBackup, format: Theme.dateFormat) }
                    }
                } footer: {
                    Text("One encrypted file with every receipt. Save it outside this iPhone, such as on a computer or a cloud drive.")
                }
            }
            if model.isWorking {
                ProgressView("Working. Keep Perdura open.")
            }
            Section {
                // Any file can be picked: iOS may not know this kind, and the app checks it anyway.
                Button("Restore a backup", systemImage: "square.and.arrow.down", action: pickFile)
                    .labelStyle(.row)
                    .fileImporter(isPresented: $isPickingFile, allowedContentTypes: [.data]) { result in
                        Task { await model.pick(result) }
                    }
                if model.hasRestored {
                    Label("Your receipts are back", systemImage: "checkmark.circle")
                        .labelStyle(.row)
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Replaces everything in the app with what is in the file.")
            }
        }
        .disabled(model.isWorking)
        .navigationTitle("Backup")
        .navigationBarBackButtonHidden(model.isWorking)
        .interactiveDismissDisabled(model.isWorking)
        .toolbar {
            if hasCloseButton {
                ToolbarItem(placement: .cancellationAction) {
                    // Closing halfway would leave the work running, and the next visit clears its files.
                    Button("Close", systemImage: "xmark", action: close)
                        .disabled(model.isWorking)
                }
            }
        }
        .task {
            model.prepare()
        }
        .sheet(isPresented: $model.isAskingForCode, onDismiss: model.finishAsking) {
            RestoreCodeForm(model: model)
        }
        .alert(
            "Replace your receipts with this backup?", isPresented: $model.isConfirmingRestore, presenting: model.opened
        ) { _ in
            Button("Replace", role: .destructive, action: model.restore)
            Button("Cancel", role: .cancel, action: model.cleanUp)
        } message: { backup in
            Text("Made on: \(backup.createdAt, format: Theme.dateFormat)\nPurchases in it: \(backup.contents.purchases.count)\n\nWhat is in the app now will be lost.")
        }
        .alert("Some photos are missing", isPresented: $model.isReportingMissingPhotos) {
        } message: {
            Text("The backup was saved without \(model.missingPhotos) photos that could not be found.")
        }
        .problemAlert($model.problem)
    }

    private func makeBackup() {
        Task { await model.makeBackup() }
    }

    private func pickFile() {
        isPickingFile = true
    }

    private func close() {
        dismiss()
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        BackupView(library: .sample())
    }
}
#endif
