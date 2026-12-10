import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class CurrencyViewModelTests: XCTestCase {
    private let currencies = [
        Currency(id: "1", title: "Bitcoin", name: "BTC", image: ""),
        Currency(id: "4", title: "Ethereum", name: "ETH", image: "")
    ]

    private func makeViewModel(
        service: CurrencyServiceMock,
        orders: OrderServiceStub = OrderServiceStub()
    ) async -> (CurrencyViewModel, UserStore) {
        let store = UserStore(profileService: ProfileServiceStub(), orderService: orders)
        await store.load()
        return (CurrencyViewModel(currencyService: service, userStore: store), store)
    }

    func testLoadCurrencies() async {
        let (viewModel, _) = await makeViewModel(service: CurrencyServiceMock(currencies: currencies))

        await viewModel.load()

        XCTAssertEqual(viewModel.currencies.map(\.name), ["BTC", "ETH"])
        XCTAssertFalse(viewModel.isLoading)
    }

    func testLoadErrorIsShown() async {
        let (viewModel, _) = await makeViewModel(
            service: CurrencyServiceMock(error: NetworkClientError.httpStatusCode(500))
        )

        await viewModel.load()

        XCTAssertTrue(viewModel.isLoadErrorPresented)
        XCTAssertTrue(viewModel.currencies.isEmpty)
    }

    func testPayIsDisabledUntilCurrencySelected() async {
        let service = CurrencyServiceMock(currencies: currencies)
        let (viewModel, _) = await makeViewModel(service: service)
        await viewModel.load()

        XCTAssertFalse(viewModel.canPay)
        await viewModel.pay()
        let paid = await service.paidCurrencyIds
        XCTAssertTrue(paid.isEmpty, "Без выбранной валюты оплата не отправляется")

        viewModel.select(currencies[1])

        XCTAssertTrue(viewModel.canPay)
        XCTAssertTrue(viewModel.isSelected(currencies[1]))
        XCTAssertFalse(viewModel.isSelected(currencies[0]))
    }

    func testSuccessfulPaymentShowsSuccessAndClearsCart() async {
        let orders = OrderServiceStub()
        let service = CurrencyServiceMock(currencies: currencies, isPaymentSuccessful: true)
        let (viewModel, store) = await makeViewModel(service: service, orders: orders)
        await viewModel.load()
        viewModel.select(currencies[1])

        await viewModel.pay()

        XCTAssertTrue(viewModel.isSuccessPresented)
        XCTAssertFalse(viewModel.isPaymentErrorPresented)
        XCTAssertTrue(store.cartIds.isEmpty)
        let sent = await orders.sentNfts
        XCTAssertEqual(sent.last, [], "После оплаты уходит PUT пустого заказа")
        let paid = await service.paidCurrencyIds
        XCTAssertEqual(paid, ["4"])
    }

    func testClosingSuccessScreenResetsState() async {
        let (viewModel, _) = await makeViewModel(service: CurrencyServiceMock(currencies: currencies))
        await viewModel.load()
        viewModel.select(currencies[0])
        await viewModel.pay()

        viewModel.isSuccessPresented = false

        XCTAssertEqual(viewModel.paymentState, .idle)
    }

    func testDeclinedPaymentShowsError() async {
        let (viewModel, store) = await makeViewModel(
            service: CurrencyServiceMock(currencies: currencies, isPaymentSuccessful: false)
        )
        await viewModel.load()
        viewModel.select(currencies[0])

        await viewModel.pay()

        XCTAssertEqual(viewModel.paymentState, .failed(.declined))
        XCTAssertTrue(viewModel.isPaymentErrorPresented)
        XCTAssertFalse(viewModel.isPaymentSucceeded)
        XCTAssertEqual(store.cartIds, ["10", "11"], "Корзина не тронута")
    }

    func testNetworkErrorShowsErrorAndRetryWorks() async {
        let (viewModel, _) = await makeViewModel(
            service: CurrencyServiceMock(
                currencies: currencies,
                paymentError: URLError(.notConnectedToInternet)
            )
        )
        await viewModel.load()
        viewModel.select(currencies[0])

        await viewModel.pay()

        XCTAssertEqual(viewModel.paymentState, .failed(.network))
        XCTAssertTrue(viewModel.canPay, "Можно повторить")

        viewModel.isPaymentErrorPresented = false
        XCTAssertEqual(viewModel.paymentState, .idle)
    }

    func testFailedCartClearingDoesNotShowSuccess() async {
        let orders = OrderServiceStub()
        let service = CurrencyServiceMock(currencies: currencies, isPaymentSuccessful: true)
        let (viewModel, store) = await makeViewModel(service: service, orders: orders)
        await viewModel.load()
        viewModel.select(currencies[0])
        await orders.setShouldFail(true)

        await viewModel.pay()

        XCTAssertEqual(viewModel.paymentState, .failed(.cartNotCleared))
        XCTAssertFalse(viewModel.isSuccessPresented)
        XCTAssertTrue(viewModel.isPaymentErrorPresented)
        XCTAssertEqual(viewModel.paymentErrorTitle, NSLocalizedString("Payment.cartNotCleared", comment: ""))
        XCTAssertEqual(store.cartIds, ["10", "11"], "Корзина откатилась к серверной")
    }

    func testRetryAfterCartFailureClearsCartWithoutPayingAgain() async {
        let orders = OrderServiceStub()
        let service = CurrencyServiceMock(currencies: currencies, isPaymentSuccessful: true)
        let (viewModel, store) = await makeViewModel(service: service, orders: orders)
        await viewModel.load()
        viewModel.select(currencies[0])
        await orders.setShouldFail(true)
        await viewModel.pay()
        await orders.setShouldFail(false)
        viewModel.isPaymentErrorPresented = false

        await viewModel.retryPayment()

        XCTAssertTrue(viewModel.isSuccessPresented)
        XCTAssertTrue(store.cartIds.isEmpty)
        let paid = await service.paidCurrencyIds
        XCTAssertEqual(paid, ["1"], "Повтор не отправляет оплату второй раз")
    }

    func testRetryAfterNetworkErrorPaysAgain() async {
        let service = CurrencyServiceMock(
            currencies: currencies,
            paymentError: URLError(.notConnectedToInternet)
        )
        let (viewModel, _) = await makeViewModel(service: service)
        await viewModel.load()
        viewModel.select(currencies[0])
        await viewModel.pay()

        await viewModel.retryPayment()

        let paid = await service.paidCurrencyIds
        XCTAssertEqual(paid.count, 2)
        XCTAssertEqual(viewModel.paymentState, .failed(.network))
    }

    func testCancelledPaymentIsNotAnError() async {
        let (viewModel, _) = await makeViewModel(
            service: CurrencyServiceMock(currencies: currencies, paymentError: CancellationError())
        )
        await viewModel.load()
        viewModel.select(currencies[0])

        await viewModel.pay()

        XCTAssertEqual(viewModel.paymentState, .idle)
        XCTAssertFalse(viewModel.isPaymentErrorPresented)
    }
}
