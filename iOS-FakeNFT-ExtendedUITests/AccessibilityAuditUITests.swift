import XCTest

final class AccessibilityAuditUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Tests

    func testCatalog() throws {
        XCTAssertTrue(element("catalog.collection.1").waitForExistence(timeout: Timeout.loading))
        try audit()
    }

    func testCollection() throws {
        let collection = element("catalog.collection.1")
        XCTAssertTrue(collection.waitForExistence(timeout: Timeout.loading))
        collection.tap()
        XCTAssertTrue(element("nft.cart.1").waitForExistence(timeout: Timeout.loading))
        try audit()
    }

    func testEmptyCart() throws {
        app.tabBars.buttons["Корзина"].tap()
        XCTAssertTrue(element("emptyState").waitForExistence(timeout: Timeout.loading))
        try audit()
    }

    func testStatistics() throws {
        app.tabBars.buttons["Статистика"].tap()
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Alex"))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Timeout.loading))
        try audit()
    }

    func testProfile() throws {
        app.tabBars.buttons["Профиль"].tap()
        XCTAssertTrue(app.staticTexts[Self.profileName].waitForExistence(timeout: Timeout.loading))
        try audit()
    }

    // MARK: - Helpers

    private func audit() throws {
        try app.performAccessibilityAudit(for: .all) { issue in
            Self.isIntentionalTruncation(issue)
        }
    }

    private static func isIntentionalTruncation(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.auditType == .textClipped && issue.element?.elementType == .staticText
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private static let profileName = "Joaquin Phoenix"
}

private enum Timeout {
    static let loading: TimeInterval = 10
}
