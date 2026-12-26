import SwiftUI

/// Covers the whole app with a window of its own while it is locked or not in front.
///
/// A window, because a view inside the app would leave open sheets uncovered, and replacing the
/// app's view would throw away a half-filled form.
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    private let lock = AppLock.shared
    private var shield: UIWindow?
    private weak var windowScene: UIWindowScene?

    func scene(
        _ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard !RunContext.isUnderTest, let windowScene = scene as? UIWindowScene else { return }
        self.windowScene = windowScene

        let window = UIWindow(windowScene: windowScene)
        window.windowLevel = .alert + 1
        window.rootViewController = UIHostingController(rootView: ShieldView(lock: lock))
        window.accessibilityViewIsModal = true
        shield = window

        lock.onChange = { [weak self] in self?.updateShield() }
        updateShield()
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        guard shield != nil else { return }
        // At once, not in the task: by the time it runs, the app may be on its way out again.
        lock.uncover()
        Task { await lock.askOnce() }
    }

    func sceneWillResignActive(_ scene: UIScene) {
        guard shield != nil else { return }
        lock.cover()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        guard shield != nil else { return }
        lock.lock()
    }

    /// Shows or hides the covering window. Locked, it also takes the keyboard away from the app.
    private func updateShield() {
        guard let shield else { return }
        let others = windowScene?.windows.filter { $0 !== shield } ?? []
        if lock.isLocked {
            others.forEach { $0.endEditing(true) }
            shield.makeKeyAndVisible()
        } else {
            shield.isHidden = !lock.isCovered
            if shield.isKeyWindow {
                others.first?.makeKey()
            }
        }
    }
}
