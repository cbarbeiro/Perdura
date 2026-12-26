import Testing

@testable import Perdura

@MainActor
struct AppLockTests {
    /// Answers as told, and counts how often it is asked.
    private actor FakeCheck: DeviceOwnerCheck {
        private let answer: DeviceOwnerCheckResult
        private(set) var askedCount = 0
        /// Runs while the question is on the screen.
        private let whileAsking: @Sendable () async -> Void

        init(_ answer: DeviceOwnerCheckResult, whileAsking: @escaping @Sendable () async -> Void = {}) {
            self.answer = answer
            self.whileAsking = whileAsking
        }

        func run() async -> DeviceOwnerCheckResult {
            askedCount += 1
            await whileAsking()
            return answer
        }
    }

    @Test
    func startsLockedAndOpensForTheOwner() async {
        let lock = AppLock(ownerCheck: FakeCheck(.confirmed))
        #expect(lock.isLocked)
        await lock.appear()
        #expect(!lock.isLocked)
        #expect(!lock.isCovered)
    }

    @Test
    func staysLockedForAnyoneElseAndDoesNotKeepAsking() async {
        let check = FakeCheck(.refused)
        let lock = AppLock(ownerCheck: check)
        await lock.appear()
        #expect(lock.isLocked)
        // The question's own panel makes the app inactive, then active again.
        lock.cover()
        await lock.appear()
        #expect(await check.askedCount == 1)
        await lock.unlock()
        #expect(await check.askedCount == 2)
        #expect(lock.isLocked)
    }

    @Test
    func locksInTheBackgroundButOnlyCoversForAMoment() async {
        let check = FakeCheck(.confirmed)
        let lock = AppLock(ownerCheck: check)
        await lock.appear()
        lock.cover()
        #expect(lock.isCovered)
        #expect(!lock.isLocked)
        await lock.appear()
        #expect(!lock.isCovered)
        #expect(await check.askedCount == 1)

        lock.cover()
        lock.lock()
        #expect(lock.isLocked)
        await lock.appear()
        #expect(await check.askedCount == 2)
        #expect(!lock.isLocked)
    }

    @Test
    func anAnswerFromBeforeTheAppLockedAgainDoesNotOpenIt() async {
        let holder = LockHolder()
        let lock = AppLock(ownerCheck: FakeCheck(.confirmed) { await holder.lockNow() })
        holder.lock = lock
        await lock.appear()
        #expect(lock.isLocked)
    }

    @Test
    func doesNotAskWhileInTheBackground() async {
        let check = FakeCheck(.confirmed)
        let lock = AppLock(ownerCheck: check)
        // The app came to the front and left again before the question could be asked.
        lock.uncover()
        lock.cover()
        lock.lock()
        await lock.askOnce()
        #expect(await check.askedCount == 0)
        #expect(lock.isCovered)
        await lock.appear()
        #expect(!lock.isLocked)
    }

    @Test
    func opensWithAWarningWithoutAPasscode() async {
        let lock = AppLock(ownerCheck: FakeCheck(.noPasscode))
        await lock.appear()
        #expect(!lock.isLocked)
        #expect(lock.hasNoPasscode)
    }

    @Test
    func tellsTheWindowAboutEachChange() async {
        let lock = AppLock(ownerCheck: FakeCheck(.confirmed))
        var states: [Bool] = []
        lock.onChange = { states.append(lock.isLocked) }
        await lock.appear()
        #expect(states == [true, false])
        lock.onChange = {}
    }
}

extension AppLock {
    /// What the app's window does when it comes to the front.
    fileprivate func appear() async {
        uncover()
        await askOnce()
    }
}

/// Lets a check lock the app while its question is still open.
@MainActor
private final class LockHolder {
    var lock: AppLock?

    func lockNow() {
        lock?.lock()
    }
}
