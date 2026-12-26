import SwiftUI

/// What covers the app while it is locked or not in front.
struct ShieldView: View {
    let lock: AppLock

    var body: some View {
        VStack(spacing: Theme.largeSpacing) {
            Image(systemName: "lock.shield")
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Perdura is locked")
                .font(.title2)
                .bold()
            Button("Unlock", systemImage: "lock.open", action: unlock)
                .buttonStyle(.borderedProminent)
                .tint(Theme.buttonFill)
                .controlSize(.large)
                .disabled(lock.isChecking)
        }
        // Not locked, the app is only hidden for a moment: nothing to read or press.
        .opacity(lock.isLocked ? 1 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }

    private func unlock() {
        Task { await lock.unlock() }
    }
}

#Preview {
    ShieldView(lock: AppLock(ownerCheck: SystemOwnerCheck()))
}
