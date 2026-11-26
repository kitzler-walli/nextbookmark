//
//  DemoModeUITests.swift
//  nextBookmarkUITests
//
//  The demo path App Review relies on: from a fresh install, "Try Demo"
//  shows sample bookmarks without any server; "Leave Demo" goes back to
//  setup. Also takes the App Store screenshots (attached to the result).
//

import XCTest

final class DemoModeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func shot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testTryDemoAndLeave() {
        let app = XCUIApplication()
        app.launch()

        // Fresh state: leave a demo from an earlier run first.
        if app.staticTexts["demoBanner"].waitForExistence(timeout: 2) {
            app.buttons["Settings"].tap()
            app.buttons["leaveDemoButton"].tap()
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }

        let tryDemo = app.buttons["tryDemoPromptButton"]
        XCTAssertTrue(tryDemo.waitForExistence(timeout: 5))
        tryDemo.tap()

        XCTAssertTrue(app.staticTexts["demoBanner"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Example Domain"].waitForExistence(timeout: 5))
        shot(app, "01-bookmarks")

        app.staticTexts["Work"].tap()
        XCTAssertTrue(app.staticTexts["Team Wiki"].waitForExistence(timeout: 5))
        shot(app, "02-folder")

        app.staticTexts["Team Wiki"].tap()
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5))
        shot(app, "03-edit")
        app.buttons["Cancel"].firstMatch.tap()

        app.buttons["Settings"].tap()
        let leave = app.buttons["leaveDemoButton"]
        XCTAssertTrue(leave.waitForExistence(timeout: 5))
        shot(app, "04-settings")
        leave.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()

        XCTAssertTrue(app.buttons["tryDemoPromptButton"].waitForExistence(timeout: 5), "leaving the demo returns to setup")
    }
}
