import XCTest

final class LocalizationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testEnglishInterface() {
        let app = launch(language: "en", locale: "en_US")

        XCTAssertTrue(app.tabBars.buttons["Catalog"].waitForExistence(timeout: Timeout.loading))
        XCTAssertTrue(app.tabBars.buttons["Cart"].exists)
        XCTAssertTrue(app.tabBars.buttons["Statistics"].exists)
        XCTAssertTrue(app.tabBars.buttons["Profile"].exists)
    }

    func testRussianInterface() {
        let app = launch(language: "ru", locale: "ru_RU")

        XCTAssertTrue(app.tabBars.buttons["Каталог"].waitForExistence(timeout: Timeout.loading))
        XCTAssertTrue(app.tabBars.buttons["Корзина"].exists)
    }

    // MARK: - Helpers

    private func launch(language: String, locale: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ui-testing",
            "-AppleLanguages",
            "(\(language))",
            "-AppleLocale",
            locale
        ]
        app.launch()
        return app
    }
}

private enum Timeout {
    static let loading: TimeInterval = 10
}
