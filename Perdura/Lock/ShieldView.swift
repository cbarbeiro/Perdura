import SwiftUI

/// What covers the app while it is locked or not in front.
struct ShieldView: View {
    let lock: AppLock

    var body: some View {
        MessageScreen {
            ReceiptMark()
                .fill(.tint)
        } words: {
            Text("Perdura is locked")
                .font(.title2)
                .fontWeight(.semibold)
                .accessibilityAddTraits(.isHeader)
        } actions: {
            Button("Unlock", systemImage: "lock.open", action: unlock)
                .buttonStyle(.filled)
                .disabled(lock.isChecking)
        }
        // Not locked, the app is only hidden for a moment: nothing to read or press.
        .opacity(lock.isLocked ? 1 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Behind the words and never faded: this is what hides the receipts.
        .background(Color.canvas)
    }

    private func unlock() {
        Task { await lock.unlock() }
    }
}

#Preview {
    ShieldView(lock: AppLock(ownerCheck: SystemOwnerCheck()))
}
