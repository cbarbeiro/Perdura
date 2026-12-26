import SwiftUI

extension Optional {
    /// Whether there is a value, in the form alerts and sheets bind to: closing them clears it.
    var isPresent: Bool {
        get { self != nil }
        set { if !newValue { self = nil } }
    }
}

extension View {
    /// Shows a problem as an alert until the user closes it.
    func problemAlert(_ problem: Binding<LocalizedStringResource?>) -> some View {
        alert("That did not work", isPresented: problem.isPresent) {
        } message: {
            if let reason = problem.wrappedValue {
                Text(reason)
            }
        }
    }
}
