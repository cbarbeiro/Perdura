import XCTest

/// Taps through the app's main flows from outside, as a user would.
///
/// The app starts with the made-up purchases of `SampleData`, in a temporary folder of its own and
/// without the lock, so the tests never meet real receipts and each one starts with the same list.
/// Only the backup's recovery code stays in the Simulator's keychain from one test to the next.
/// XCTest, not Swift Testing: only XCTest can drive an app from outside.
@MainActor
final class MainFlowTests: XCTestCase {
    private static let patience = XCUIApplication.patience

    // MARK: - Purchases

    func testAddingAPurchase() {
        let app = startApp()
        app.buttons["Add a purchase"].tap()

        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: Self.patience))
        XCTAssertFalse(save.isEnabled, "A purchase without a name cannot be saved")

        type("Toaster", into: app.textFields["What did you buy?"])
        type("Loja Teste", into: app.textFields["Shop"])
        type("24.20", into: app.textFields["Price"])
        save.tap()

        XCTAssertTrue(save.waitForNonExistence(timeout: Self.patience), "The form closes once saved")
        search(for: "Toaster", in: app)
        open("Toaster", in: app)
        XCTAssertTrue(app.navigationBars["Toaster"].waitForExistence(timeout: Self.patience), "Its screen opens")
        XCTAssertTrue(detail("Shop", "Loja Teste", in: app).waitForExistence(timeout: Self.patience), "The shop was saved")
        XCTAssertTrue(detail("Price", "€24.20", in: app).waitForExistence(timeout: Self.patience), "The price was saved")
    }

    func testDiscardingANewPurchase() {
        let app = startApp()
        app.buttons["Add a purchase"].tap()
        type("Toaster", into: app.textFields["What did you buy?"])

        app.buttons["Cancel"].tap()
        let discard = app.buttons["Discard"]
        XCTAssertTrue(discard.waitForExistence(timeout: Self.patience), "What was typed is not lost without asking")
        discard.tap()

        XCTAssertTrue(app.buttons["Save"].waitForNonExistence(timeout: Self.patience))
        search(for: "Toaster", in: app)
        XCTAssertTrue(row("Dishwasher", in: app).waitForNonExistence(timeout: Self.patience), "The search is done")
        XCTAssertFalse(row("Toaster", in: app).exists)
    }

    func testEditingAPurchase() {
        let app = startApp()
        open("Headphones", in: app)
        tapWhenReady(app.buttons["Edit"])

        let name = app.textFields["What did you buy?"]
        XCTAssertTrue(name.waitForExistence(timeout: Self.patience))
        // At the end of the field, so that the new words follow the old ones.
        name.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        name.typeText(" for work")
        app.buttons["Save"].tap()

        XCTAssertTrue(app.navigationBars["Headphones for work"].waitForExistence(timeout: Self.patience))
    }

    func testDeletingAPurchase() {
        let app = startApp()
        open("Headphones", in: app)

        let delete = app.buttons["Delete this purchase"]
        scroll(to: delete, in: app)
        delete.tap()
        tapWhenReady(app.buttons["Delete"])

        XCTAssertTrue(row("Dishwasher", in: app).waitForExistence(timeout: Self.patience), "The list is back")
        XCTAssertTrue(row("Headphones", in: app).waitForNonExistence(timeout: Self.patience))
    }

    // MARK: - Finding

    /// The slip at the top is the purchase whose warranty ends next, and the only entry for it.
    func testOpeningTheWarrantyThatEndsNext() {
        let app = startApp()
        XCTAssertTrue(row("Dishwasher", in: app).waitForExistence(timeout: Self.patience))
        XCTAssertEqual(
            app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", "Dishwasher")).count, 1,
            "The slip is the purchase, not a second entry for it"
        )
        open("Dishwasher", in: app)
        XCTAssertTrue(app.navigationBars["Dishwasher"].waitForExistence(timeout: Self.patience))
    }

    func testChoosingAnArea() {
        let app = startApp()
        tapWhenReady(app.buttons["Kitchen"])

        XCTAssertTrue(row("Headphones", in: app).waitForNonExistence(timeout: Self.patience))
        XCTAssertTrue(row("Dishwasher", in: app).exists)
        XCTAssertTrue(row("Electric kettle", in: app).exists)

        app.buttons["All"].tap()
        XCTAssertTrue(row("Headphones", in: app).waitForExistence(timeout: Self.patience))
    }

    func testSearching() {
        let app = startApp()
        search(for: "Bebé", in: app)

        XCTAssertTrue(row("Dishwasher", in: app).waitForNonExistence(timeout: Self.patience))
        XCTAssertTrue(row("Child car seat", in: app).exists, "The search looks at the shop too")
    }

    // MARK: - Settings

    func testAddingAnArea() {
        let app = startApp()
        tapWhenReady(app.buttons["Settings"])
        tapWhenReady(app.buttons["Areas"])
        tapWhenReady(app.buttons["Add an area"])
        type("Garage", into: app.textFields["Name"])
        app.buttons["Save"].tap()

        XCTAssertTrue(row("Garage", in: app).waitForExistence(timeout: Self.patience))
    }

    func testBackupWaitsForTheRecoveryCode() {
        let app = startApp()
        tapWhenReady(app.buttons["Settings"])
        tapWhenReady(app.buttons["Backup"])

        XCTAssertTrue(app.buttons["Show the recovery code"].waitForExistence(timeout: Self.patience))
        XCTAssertFalse(app.buttons["Make a backup"].isEnabled, "Nobody could open a backup without the code")
    }

    /// With the switch off, a restore replaces the recovery code, so whoever holds the open app must
    /// not be able to turn it off before the owner has asked for the code.
    func testTheSavedCodeSwitchWaitsForTheCode() {
        let app = startApp(hasSavedCode: true)
        tapWhenReady(app.buttons["Settings"])
        tapWhenReady(app.buttons["Backup"])
        // The first visit may have to make the code, and a new one counts as not saved.
        XCTAssertTrue(app.buttons["Show the recovery code"].waitForExistence(timeout: Self.patience))
        tapWhenReady(app.navigationBars["Backup"].buttons.firstMatch)
        tapWhenReady(app.buttons["Backup"])

        let saved = app.switches["I have saved this code"]
        XCTAssertTrue(saved.waitForExistence(timeout: Self.patience))
        XCTAssertEqual(saved.value as? String, "1")
        XCTAssertFalse(saved.isEnabled, "Anyone could turn it off while the code is hidden")
        XCTAssertTrue(app.buttons["Make a backup"].isEnabled)

        tapWhenReady(app.buttons["Show the recovery code"])
        XCTAssertTrue(app.buttons["Copy for 2 minutes"].waitForExistence(timeout: Self.patience))
        XCTAssertTrue(saved.isEnabled)
    }

    // MARK: - Steps

    /// Starts the app; the test ends at its first failure, since the next step would fail too.
    private func startApp(hasSavedCode: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        return .started(hasSavedCode: hasSavedCode)
    }

    /// The row whose text starts with the given name.
    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    /// A line of a purchase's screen. Its title and value can be one text to iOS, such as "Shop, Loja Teste".
    private func detail(_ title: String, _ value: String, in app: XCUIApplication) -> XCUIElement {
        let line = NSPredicate(format: "label == %@ OR (label BEGINSWITH %@ AND label CONTAINS %@)", value, title, value)
        return app.staticTexts.matching(line).firstMatch
    }

    private func open(_ name: String, in app: XCUIApplication) {
        tapWhenReady(row(name, in: app))
    }

    private func search(for text: String, in app: XCUIApplication) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "No search field")
        field.tapToType(in: app)
        field.typeText(text)
    }

    private func type(_ text: String, into field: XCUIElement) {
        tapWhenReady(field)
        field.typeText(text)
    }

    private func tapWhenReady(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: Self.patience), "Not on the screen: \(element)")
        element.tap()
    }

    /// Scrolls down until the element can be pressed. A list creates its rows only when they are near.
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 where !(element.exists && element.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(element.exists, "Not found by scrolling: \(element)")
    }
}
