import XCTest

final class OnboardingUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-show-onboarding", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    func testTapThroughPagesAndStart() {
        let onboarding = element("onboarding")
        XCTAssertTrue(onboarding.waitForExistence(timeout: Timeout.loading))

        tapRightSide()
        tapRightSide()

        let start = element("onboarding.start")
        XCTAssertTrue(start.waitForExistence(timeout: Timeout.interaction), "На последней странице есть «Что внутри?»")
        XCTAssertFalse(element("onboarding.close").exists, "На последней странице нет крестика")
        start.tap()

        waitForDisappearance(onboarding)
        XCTAssertTrue(
            element("catalog.collection.1").waitForExistence(timeout: Timeout.loading),
            "После онбординга открыт Каталог"
        )
    }

    func testCloseSkipsOnboarding() {
        let close = element("onboarding.close")
        XCTAssertTrue(close.waitForExistence(timeout: Timeout.loading))

        close.tap()

        waitForDisappearance(element("onboarding"))
        XCTAssertTrue(element("catalog.collection.1").waitForExistence(timeout: Timeout.loading))
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func waitForDisappearance(_ element: XCUIElement) {
        let isGone = NSPredicate(format: "exists == false")
        expectation(for: isGone, evaluatedWith: element)
        waitForExpectations(timeout: Timeout.interaction)
    }

    private func tapRightSide() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.6)).tap()
    }
}

private enum Timeout {
    static let interaction: TimeInterval = 5
    static let loading: TimeInterval = 10
}
