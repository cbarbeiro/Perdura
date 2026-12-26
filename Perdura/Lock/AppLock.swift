import Observation

/// Keeps the app locked until its owner is confirmed, and covered whenever it is not in front.
@MainActor
@Observable
final class AppLock {
    /// The app's one lock, shared by its screens and the window that covers them.
    static let shared = AppLock(ownerCheck: SystemOwnerCheck())

    private(set) var isLocked = true
    /// Whether the screen is hidden for the app switcher, locked or not.
    private(set) var isCovered = false
    private(set) var isChecking = false
    /// Whether the iPhone has no passcode, in which case the app cannot lock itself.
    private(set) var hasNoPasscode = false

    /// Called after each change, for the window that covers the app.
    @ObservationIgnored var onChange: () -> Void = {}

    @ObservationIgnored private let ownerCheck: any DeviceOwnerCheck
    /// Whether the owner was already asked since the app locked. Asking again by itself after a
    /// cancelled check would never end: the check's own panel makes the app inactive and active.
    @ObservationIgnored private var hasAsked = false
    /// How many times the app has locked, so that a check that began before the last time cannot
    /// open the app after it.
    @ObservationIgnored private var lockCount = 0

    init(ownerCheck: any DeviceOwnerCheck) {
        self.ownerCheck = ownerCheck
    }

    /// The app is about to leave the front: hide what is on the screen.
    func cover() {
        isCovered = true
        onChange()
    }

    /// The app has left the front: lock it.
    func lock() {
        isCovered = true
        isLocked = true
        hasAsked = false
        lockCount += 1
        onChange()
    }

    /// The app is in front again: show it, unless it is locked.
    func uncover() {
        isCovered = false
        onChange()
    }

    /// Asks for the owner once after each time the app locked, and only while it is in front.
    func askOnce() async {
        guard isLocked, !isCovered, !hasAsked else { return }
        await unlock()
    }

    /// Asks for the owner.
    func unlock() async {
        guard isLocked, !isChecking else { return }
        isChecking = true
        hasAsked = true
        let countBefore = lockCount
        let result = await ownerCheck.run()
        isChecking = false
        guard lockCount == countBefore else { return }
        hasNoPasscode = result == .noPasscode
        isLocked = result == .refused
        onChange()
    }
}
