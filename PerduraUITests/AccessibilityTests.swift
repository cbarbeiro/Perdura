import XCTest

/// Lets Xcode's accessibility audit go over the main screens: contrast, text size, cut text, names
/// and the size of what can be pressed.
///
/// It cannot judge whether a name makes sense or the order is right: that is read in the code, and
/// tried with VoiceOver on an iPhone.
@MainActor
final class AccessibilityTests: XCTestCase {
    /// Two checks are left to `testOneArea`, where nothing disturbs them:
    /// - contrast: the search bar floats over the last row, and the audit reads that row's colours
    ///   through its glass;
    /// - texts without a name: it reads the print on the receipts' photos. Those are hidden from
    ///   VoiceOver on purpose, since the row says what was bought and where.
    ///
    /// The two "clipped" texts are taken for a false alarm only because everything on this screen also
    /// passes without an allowance: the rows in `testEachRowAlone`, the slip in `testOneArea`.
    func testTheList() throws {
        try audit(startApp(), for: .all.subtracting([.contrast, .elementDetection]), falseClips: 2)
    }

    /// With several rows on the screen, the audit says that some texts "may be clipped at larger sizes",
    /// and does not say which. It says so at the largest size too, where there is no larger one and
    /// every text has its full height. The same rows, one at a time, have to pass without any
    /// allowance: a text that is really cut would be cut here too. The picture
    /// `list-whole-largest-text` shows them all.
    func testEachRowAlone() throws {
        for name in ["Child car seat", "Headphones", "Office chair", "Garden lamp"] {
            let app = startApp()
            let search = app.searchFields.firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: XCUIApplication.patience))
            search.tapToType(in: app)
            app.typeText("\(name)\n")
            XCTAssertTrue(row("Dishwasher", in: app).waitForNonExistence(timeout: XCUIApplication.patience))
            XCTAssertTrue(row(name, in: app).exists)
            try audit(app, for: .textClipped)
        }
    }

    /// One area has the slip and a single expired row without a photo, so nothing lies under the search
    /// bar. Every check applies to both, cut text included, without an allowance.
    func testOneArea() throws {
        let app = startApp()
        press(app.buttons["Kitchen"])
        XCTAssertTrue(row("Headphones", in: app).waitForNonExistence(timeout: XCUIApplication.patience))
        XCTAssertTrue(row("Dishwasher", in: app).exists)
        XCTAssertTrue(row("Electric kettle", in: app).exists)
        // The list changes with an animation, and colours measured halfway are not those of the screen.
        Thread.sleep(forTimeInterval: 1)
        try audit(app)
    }

    func testAPurchase() throws {
        let app = startApp()
        press(row("Dishwasher", in: app))
        XCTAssertTrue(app.navigationBars["Dishwasher"].waitForExistence(timeout: XCUIApplication.patience))
        try audit(app)
    }

    /// The check for texts without a name is left out: it finds the titles beside the fields and the
    /// "€", which `FormField` hides from VoiceOver because the field itself says them. That the fields
    /// do say them is asserted here instead.
    func testTheForm() throws {
        let app = startApp()
        press(app.buttons["Add a purchase"])
        XCTAssertTrue(app.textFields["What did you buy?"].waitForExistence(timeout: XCUIApplication.patience))
        XCTAssertTrue(app.textFields["Shop"].exists)
        XCTAssertTrue(app.textFields["Price"].exists)
        try audit(app, for: .all.subtracting(.elementDetection))
    }

    func testTheSettings() throws {
        let app = startApp()
        press(app.buttons["Settings"])
        XCTAssertTrue(app.buttons["Backup"].waitForExistence(timeout: XCUIApplication.patience))
        try audit(app)
    }

    func testTheBackup() throws {
        let app = startApp()
        press(app.buttons["Settings"])
        press(app.buttons["Backup"])
        press(app.buttons["Show the recovery code"])
        XCTAssertTrue(app.buttons["Copy for 2 minutes"].waitForExistence(timeout: XCUIApplication.patience))
        try audit(app)
    }

    // MARK: - Steps

    /// Starts the app; a test goes on after a failure, so that one run names every problem.
    private func startApp() -> XCUIApplication {
        continueAfterFailure = true
        return .started()
    }

    private func row(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func press(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: XCUIApplication.patience), "Not on the screen: \(element)")
        element.tap()
    }

    /// Reports the texts that are too faint.
    ///
    /// Contrast is measured on its own, before the checks that try other text sizes. Even so, the audit
    /// has called a clear text faint on a screen that stood still, and passed it in the next run. So a
    /// text fails the test when two measurements in a row name it; one named only once is written in
    /// the log, to be looked at.
    private func auditContrast(_ app: XCUIApplication) throws {
        let first = try faintTexts(in: app)
        guard !first.isEmpty else { return }
        let second = try faintTexts(in: app)
        for text in first.intersection(second).sorted() {
            XCTFail("Too little contrast, twice in a row: \(text)")
        }
        let once = first.symmetricDifference(second)
        if !once.isEmpty {
            XCTContext.runActivity(named: "Too little contrast, in one of two measurements: \(once.sorted())") { _ in }
        }
    }

    /// The texts whose contrast the audit finds too low, or barely enough. It words the two differently
    /// ("Contrast failed for …"), so only what follows is kept: the same text counts as the same.
    private func faintTexts(in app: XCUIApplication) throws -> Set<String> {
        var found: Set<String> = []
        try againIfOutOfTime {
            try app.performAccessibilityAudit(for: .contrast) { issue in
                let description = issue.detailedDescription
                found.insert(description.split(separator: " for ", maxSplits: 1).last.map(String.init) ?? description)
                return true
            }
        }
        return found
    }

    /// Runs an audit, and once more if it did not finish in time: on a slow Simulator it can stop
    /// without a result. A second time out, or any other error, fails the test.
    private func againIfOutOfTime(_ runAudit: () throws -> Void) throws {
        do {
            try runAudit()
        } catch let error as NSError
            where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56 {
            XCTContext.runActivity(named: "The audit ran out of time: run again") { _ in }
            try runAudit()
        }
    }

    /// Runs the audit and reports each problem.
    ///
    /// - Parameters:
    ///   - checks: What to look for.
    ///   - falseClips: How many "clipped" texts without a name are known to be false on this screen.
    ///     One more, or one that names its element, is reported.
    private func audit(
        _ app: XCUIApplication, for checks: XCUIAccessibilityAuditType = .all, falseClips: Int = 0
    ) throws {
        if checks.contains(.contrast) { try auditContrast(app) }
        try againIfOutOfTime {
            var namelessClips = 0
            try app.performAccessibilityAudit(for: checks.subtracting(.contrast)) { issue in
                // The system's own form rows grow with the text, but not at every step. The pictures at
                // the largest size show that they do; a text that never grows is still reported.
                var isKnown = issue.auditType == .dynamicType
                    && issue.compactDescription.localizedStandardContains("partially")
                if issue.auditType == .textClipped, issue.element == nil {
                    namelessClips += 1
                    isKnown = namelessClips <= falseClips
                }
                if !isKnown {
                    let place = issue.element.map { "\($0)" } ?? "no element named"
                    XCTFail("\(issue.compactDescription). \(issue.detailedDescription) (\(place))")
                }
                // True tells the audit not to report it a second time.
                return true
            }
        }
    }
}
