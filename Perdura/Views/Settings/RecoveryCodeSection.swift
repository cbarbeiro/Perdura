import SwiftUI
import UniformTypeIdentifiers

/// The code that opens the user's backups, to be saved before the first one is made.
struct RecoveryCodeSection: View {
    @Bindable var model: BackupModel

    @State private var isShown: Bool
    @State private var copyCount = 0

    /// How long a copied code stays on the clipboard, in seconds.
    private static let clipboardTime = 120.0

    /// Hides the code until the iPhone's owner asks for it, unless told otherwise.
    init(model: BackupModel, isShown: Bool = false) {
        self.model = model
        _isShown = State(initialValue: isShown)
    }

    var body: some View {
        // A section of its own: the slip is a thing to keep, not a row above the others.
        if isShown, let code = model.code {
            Section {
                // A line may end only between two groups, where the invisible space is.
                Text(code.formatted.replacing("-", with: "-\u{200B}"))
                    .font(.title3.monospaced())
                    .privacySensitive()
                    .accessibilityLabel(Text(code.formatted).speechSpellsOutCharacters())
                    // In line with the form's other texts.
                    .slip(.slip, inset: Theme.formInset)
                    .foregroundStyle(.white)
                    // Clear of the row's rounded corners, which would cut the torn edge.
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Theme.largeSpacing, trailing: 0))
                    .listRowBackground(Color.clear)
            } header: {
                Text("Recovery code")
            }
            // The row already keeps the space under it.
            .listSectionSpacing(0)
        }
        Section {
            if model.code != nil {
                if isShown {
                    Button("Copy for 2 minutes", systemImage: "doc.on.doc", action: copy)
                        .labelStyle(.row)
                        .sensoryFeedback(.success, trigger: copyCount)
                } else {
                    Button("Show the recovery code", systemImage: "eye", action: show)
                        .labelStyle(.row)
                }
                // Only while the code is shown, so only by the iPhone's owner: with the switch off,
                // restoring a backup replaces the code with the one that opened it.
                Toggle("I have saved this code", isOn: $model.hasSavedCode)
                    .tint(Theme.buttonFill)
                    .disabled(!isShown)
                    .opacity(isShown ? 1 : Theme.disabledOpacity)
            }
        } header: {
            if !isShown || model.code == nil {
                Text("Recovery code")
            }
        } footer: {
            Text("The only way to open a backup, so save it in your password manager or on paper, away from the backup. Nobody can recover it for you.")
                .foregroundStyle(.quiet)
        }
    }

    private func show() {
        Task {
            if await model.mayShowCode() { isShown = true }
        }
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
