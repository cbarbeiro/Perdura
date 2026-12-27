import SwiftUI

/// Opens the library once the app is unlocked, and keeps the reminders in step with it.
struct RootView: View {
    let library: Library
    let lock: AppLock

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingsKey.reminders) private var areRemindersOn = true
    /// How many times the app has come to the front.
    @State private var activations = 0

    /// What the reminders depend on: a change here plans them again. Coming back to the app counts,
    /// because the user may have allowed notifications meanwhile.
    private struct ReminderSource: Equatable {
        let activations: Int
        let isReady: Bool
        let areRemindersOn: Bool
        let purchases: [Purchase]
    }

    var body: some View {
        VStack {
            switch library.state {
            case .waiting:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.canvas)
            case .ready:
                PurchaseList(library: library, hasNoPasscode: lock.hasNoPasscode)
            case .failed(let failure):
                LibraryFailureView(library: library, failure: failure)
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { activations += 1 }
        }
        .task(id: lock.isLocked) {
            openIfUnlocked()
        }
        .task(id: reminderSource) {
            await planReminders()
        }
    }

    private var reminderSource: ReminderSource {
        ReminderSource(
            activations: activations,
            isReady: library.state == .ready,
            areRemindersOn: areRemindersOn,
            purchases: library.purchases
        )
    }

    private func openIfUnlocked() {
        guard !lock.isLocked else { return }
        library.open()
    }

    private func planReminders() async {
        guard library.state == .ready else { return }
        let reminders = areRemindersOn ? ReminderPlan.reminders(for: library.purchases, after: .now) : []
        await ReminderScheduler.replaceAll(with: reminders)
    }
}
