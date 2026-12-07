import XCTest

final class PurchaseFlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Tests

    func testBuyNftFromCatalog() {
        openCollection(id: "1")
        addToCart(nftId: "1")

        app.tabBars.buttons["Корзина"].tap()
        tapWhenReady(element("cart.toPayment"))

        tapWhenReady(element("currency.4"))
        let pay = element("currency.pay")
        XCTAssertTrue(pay.isEnabled, "После выбора валюты «Оплатить» активна")
        pay.tap()

        XCTAssertTrue(
            element("payment.success").waitForExistence(timeout: Timeout.loading),
            "Показан экран успешной оплаты"
        )
        let backToCart = element("payment.backToCart")
        let isReady = NSPredicate(format: "isEnabled == true AND isHittable == true")
        expectation(for: isReady, evaluatedWith: backToCart)
        waitForExpectations(timeout: Timeout.interaction)
        backToCart.tap()

        XCTAssertTrue(
            element("emptyState").waitForExistence(timeout: Timeout.interaction),
            "После оплаты корзина пуста"
        )
    }

    func testPayButtonDisabledUntilCurrencySelected() {
        openCollection(id: "1")
        addToCart(nftId: "2")

        app.tabBars.buttons["Корзина"].tap()
        tapWhenReady(element("cart.toPayment"))

        let pay = element("currency.pay")
        XCTAssertTrue(pay.waitForExistence(timeout: Timeout.loading))
        XCTAssertFalse(pay.isEnabled, "Без выбранной валюты оплатить нельзя")
    }

    // MARK: - Steps

    private func openCollection(id: String) {
        tapWhenReady(element("catalog.collection.\(id)"))
    }

    private func addToCart(nftId: String) {
        let button = element("nft.cart.\(nftId)")
        tapWhenReady(button)
        let isInCart = NSPredicate(format: "label == %@", "Убрать из корзины")
        expectation(for: isInCart, evaluatedWith: button)
        waitForExpectations(timeout: Timeout.interaction)
        tapWhenReady(element("nav.back"))
    }

    // MARK: - Helpers

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func tapWhenReady(
        _ element: XCUIElement,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            element.waitForExistence(timeout: Timeout.loading),
            "Не дождались элемента \(element)",
            file: file,
            line: line
        )
        let isHittable = NSPredicate(format: "isHittable == true")
        expectation(for: isHittable, evaluatedWith: element)
        waitForExpectations(timeout: Timeout.interaction)
        element.tap()
    }
}

private enum Timeout {
    static let interaction: TimeInterval = 5
    static let loading: TimeInterval = 10
}
