import XCTest

extension XCUIElement {
    /// Taps a field and waits until the keyboard writes somewhere, so that text can be typed.
    ///
    /// A slow Simulator can lose a tap, and then no wait helps: the field is tapped once more. If that
    /// does not help either, typing fails and says so.
    func tapToType(in app: XCUIApplication) {
        let focused = app.descendants(matching: .any)
            .matching(NSPredicate(format: "hasKeyboardFocus == 1")).firstMatch
        tap()
        if !focused.waitForExistence(timeout: XCUIApplication.patience) {
            XCTContext.runActivity(named: "The tap was lost: tapped again") { _ in tap() }
            _ = focused.waitForExistence(timeout: XCUIApplication.patience)
        }
    }
}
