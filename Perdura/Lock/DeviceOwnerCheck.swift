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
    func run() async -> DeviceOwnerCheckResult {
        let context = LAContext()
        let reason = String(localized: "Unlock your receipts")
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
                ? .confirmed : .refused
        } catch LAError.passcodeNotSet {
            return .noPasscode
        } catch {
            return .refused
        }
    }
}
