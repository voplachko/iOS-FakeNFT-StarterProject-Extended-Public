import XCTest
@testable import iOS_FakeNFT_Extended

final class CurrencyServiceTests: XCTestCase {
    private let currenciesJSON = """
    [
      {"title": "Bitcoin", "name": "BTC", "image": "https://example.com/btc.png", "id": "1"},
      {"title": "Ethereum", "name": "ETH", "image": "https://example.com/eth.png", "id": "4"}
    ]
    """

    func testLoadCurrencies() async throws {
        let client = RoutingNetworkClientStub(routes: ["/api/v1/currencies": currenciesJSON])
        let service = CurrencyServiceImpl(networkClient: client)

        let currencies = try await service.loadCurrencies()

        XCTAssertEqual(currencies.map(\.name), ["BTC", "ETH"])
        XCTAssertEqual(currencies.first?.title, "Bitcoin")
    }

    func testPaySendsGetToPaymentPathAndReturnsSuccess() async throws {
        let client = RoutingNetworkClientStub(routes: [
            "/api/v1/orders/1/payment/4": #"{"success": true, "orderId": "1", "id": "4"}"#
        ])
        let service = CurrencyServiceImpl(networkClient: client)

        let result = try await service.pay(currencyId: "4")

        XCTAssertTrue(result.success)
        XCTAssertEqual(result.orderId, "1")
        let paths = await client.requestedPaths
        XCTAssertEqual(paths, ["/api/v1/orders/1/payment/4"])
    }

    func testPayReturnsUnsuccessfulResult() async throws {
        let client = RoutingNetworkClientStub(routes: [
            "/api/v1/orders/1/payment/2": #"{"success": false, "orderId": "1", "id": "2"}"#
        ])

        let result = try await CurrencyServiceImpl(networkClient: client).pay(currencyId: "2")

        XCTAssertFalse(result.success)
    }

    func testPaymentRequestIsGet() {
        let request = PaymentRequest(currencyId: "3")
        XCTAssertEqual(request.httpMethod, .get)
        XCTAssertNil(request.formFields)
    }
}
