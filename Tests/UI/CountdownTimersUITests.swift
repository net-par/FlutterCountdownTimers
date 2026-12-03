import XCTest

final class CountdownTimersUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = reset ? ["--ui-testing", "--reset-data"] : ["--ui-testing"]
        app.launch()
        return app
    }

    private func openSettings(_ app: XCUIApplication) -> XCUIElement {
        app.buttons["footerMenu"].tap()
        for id in ["countdownSettings", "privacyPolicy", "support"] {
            XCTAssertTrue(app.buttons[id].isHittable)
        }
        XCTAssertFalse(app.buttons["Export Timers"].exists)
        XCTAssertFalse(app.buttons["Import Timers"].exists)
        app.buttons["countdownSettings"].tap()
        let toggle = app.switches["hoursAt72"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        return toggle
    }

    func testFooterSettingsDefaultAndPersistedChanges() {
        let app = launch()
        var toggle = openSettings(app)
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        app.terminate()
        let relaunched = launch(reset: false)
        toggle = openSettings(relaunched)
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "0")
        relaunched.terminate()
        XCTAssertEqual(openSettings(launch(reset: false)).value as? String, "0")
    }

    private func addTimer(_ name: String, in app: XCUIApplication) {
        app.buttons["addTimer"].tap()
        let field = app.textFields["eventName"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(name)
        app.buttons["saveTimer"].tap()
        XCTAssertTrue(app.buttons["timer-\(name)"].waitForExistence(timeout: 5))
    }

    func testCreateOpenEditAndRelaunch() {
        let app = launch()
        addTimer("Vacation", in: app)
        addTimer("Concert", in: app)
        app.buttons["timer-Vacation"].tap()
        XCTAssertTrue(app.navigationBars["Vacation"].exists)
        XCTAssertTrue(app.buttons["shareTimer"].exists)
        app.buttons["Edit"].tap()
        let name = app.textFields["eventName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.value as? String, "Vacation")
        name.tap()
        name.typeText(" Day")
        app.buttons["saveTimer"].tap()
        XCTAssertTrue(app.navigationBars["Vacation Day"].waitForExistence(timeout: 5))
        app.terminate()
        let home = launch(reset: false)
        XCTAssertTrue(home.buttons["timer-Vacation Day"].exists)
        XCTAssertTrue(home.buttons["timer-Concert"].exists)
    }

    func testLongPressDragPersistsNewOrder() {
        let app = launch()
        addTimer("First", in: app)
        addTimer("Second", in: app)
        let first = app.buttons["timer-First"]
        let second = app.buttons["timer-Second"]
        XCTAssertLessThan(first.frame.midY, second.frame.midY)
        first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.8, thenDragTo: second.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
        let moved = NSPredicate { _, _ in first.frame.midY > second.frame.midY }
        expectation(for: moved, evaluatedWith: nil)
        waitForExpectations(timeout: 5)
        app.terminate()
        let home = launch(reset: false)
        XCTAssertGreaterThan(home.buttons["timer-First"].frame.midY, home.buttons["timer-Second"].frame.midY)
    }

    func testExpiredTimerShowsCompletionAndDoneReturnsHome() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-data", "--seed-expired"]
        app.launch()
        app.buttons["timer-Birthday"].tap()
        XCTAssertTrue(app.staticTexts["It's time!"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["🎂"].exists)
        app.buttons["completionDone"].tap()
        XCTAssertTrue(app.navigationBars["Countdown Timers"].exists)
    }
}
