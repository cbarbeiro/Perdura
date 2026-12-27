import LocalAuthentication

/// Asks iOS whether the person holding the iPhone is its owner.
protocol DeviceOwnerCheck: Sendable {
    func run() async -> DeviceOwnerCheckResult
}

/// The answer to that question.
enum DeviceOwnerCheckResult: Sendable {
    case confirmed
    /// The check failed or was cancelled.
    case refused
    /// The iPhone has no passcode, so there is nothing to check against.
    case noPasscode
}

/// The real check: Face ID or Touch ID, with the iPhone's passcode when that fails.
struct SystemOwnerCheck: DeviceOwnerCheck {
    /// What iOS says the check is for. With Face ID it shows only when the passcode is asked for.
    var reason: LocalizedStringResource = "Unlock your receipts"

    func run() async -> DeviceOwnerCheckResult {
        let context = LAContext()
        let text = String(localized: reason)
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: text)
                ? .confirmed : .refused
        } catch LAError.passcodeNotSet {
            return .noPasscode
        } catch {
            return .refused
        }
    }
}
