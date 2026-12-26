import SwiftUI
import UniformTypeIdentifiers

/// The code that opens the user's backups, to be saved before the first one is made.
struct RecoveryCodeSection: View {
    @Bindable var model: BackupModel

    @State private var isShown = false
    @State private var copyCount = 0

    /// How long a copied code stays on the clipboard, in seconds.
    private static let clipboardTime = 120.0

    var body: some View {
        Section {
            if let code = model.code {
                if isShown {
                    Text(code.formatted)
                        .font(.body.monospaced())
                        .privacySensitive()
                        .speechSpellsOutCharacters()
                    Button("Copy for 2 minutes", systemImage: "doc.on.doc", action: copy)
                        .labelStyle(.row)
                        .sensoryFeedback(.success, trigger: copyCount)
                } else {
                    Button("Show the recovery code", systemImage: "eye", action: show)
                        .labelStyle(.row)
                }
                let canConfirm = isShown || model.hasSavedCode
                Toggle("I have saved this code", isOn: $model.hasSavedCode)
                    .disabled(!canConfirm)
                    .opacity(canConfirm ? 1 : Theme.disabledOpacity)
            }
        } header: {
            Text("Recovery code")
        } footer: {
            Text("The only way to open a backup, so save it in your password manager or on paper, away from the backup. Nobody can recover it for you.")
        }
    }

    private func show() {
        isShown = true
    }

    /// Copies the code for a short time, and only on this iPhone.
    private func copy() {
        guard let code = model.code else { return }
        UIPasteboard.general.setItems(
            [[UTType.utf8PlainText.identifier: code.formatted]],
            options: [.localOnly: true, .expirationDate: Date.now.addingTimeInterval(Self.clipboardTime)]
        )
        copyCount += 1
    }
}
