import XCTest

extension XCUIApplication {
    /// How long to wait for a screen, in seconds. Generous: the Simulator can be slow at first.
    static let patience = 10.0

    /// Starts the app in English, with made-up purchases and the settings of a new user.
    ///
    /// Reminders are off, so that iOS does not ask about notifications in the middle of a test.
    ///
    /// - Parameter hasSavedCode: Whether the user has already said that they saved the recovery code.
    static func started(hasSavedCode: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-screen-tests",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_GB",
            "-areRemindersOn", "NO", "-hasSavedRecoveryCode", hasSavedCode ? "YES" : "NO",
        ]
        app.launch()
        XCTAssertTrue(app.buttons["Add a purchase"].waitForExistence(timeout: patience))
        return app
    }
}
