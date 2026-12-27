import SwiftUI

/// Says that nothing keeps others out of the receipts, because the iPhone has no passcode.
struct PasscodeWarning: View {
    var body: some View {
        Label {
            Text("This iPhone has no passcode, so anyone holding it can open your receipts. Set one in Settings.")
        } icon: {
            Image(systemName: "lock.open.trianglebadge.exclamationmark")
                .foregroundStyle(.warning)
        }
        .labelStyle(.compact)
        .font(.subheadline)
        .multilineTextAlignment(.leading)
        .card()
    }
}
