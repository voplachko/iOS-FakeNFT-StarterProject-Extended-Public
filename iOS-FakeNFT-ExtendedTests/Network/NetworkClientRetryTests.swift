import XCTest
@testable import iOS_FakeNFT_Extended

final class NetworkClientRetryTests: XCTestCase {
    private let policy = RetryPolicy(maxRetries: 2, baseDelay: .zero, jitter: 0)

    private func makeClient(_ replies: [TransportStub.Reply]) -> (DefaultNetworkClient, TransportStub) {
        let transport = TransportStub(replies: replies)
        return (DefaultNetworkClient(transport: transport, retryPolicy: policy), transport)
    }

    // MARK: - Retried

    func testServerErrorIsRetriedUntilSuccess() async throws {
        let (client, transport) = makeClient([.status(503), .status(200)])

        _ = try await client.send(request: GetRequest())

        let calls = await transport.calls
        XCTAssertEqual(calls, 2)
    }

    func testTimeoutIsRetried() async throws {
        let (client, transport) = makeClient([.failure(.timedOut), .failure(.networkConnectionLost), .status(200)])

        _ = try await client.send(request: GetRequest())

        let calls = await transport.calls
        XCTAssertEqual(calls, 3)
    }

    func testGivesUpAfterMaxRetries() async {
        let (client, transport) = makeClient([.status(500), .status(500), .status(500), .status(200)])

        do {
            _ = try await client.send(request: GetRequest())
            XCTFail("Ожидалась ошибка после исчерпания повторов")
        } catch NetworkClientError.httpStatusCode(let code) {
            XCTAssertEqual(code, 500)
        } catch {
            XCTFail("Неожиданная ошибка: \(error)")
        }
        let calls = await transport.calls
        XCTAssertEqual(calls, 3, "Один запрос и два повтора")
    }

    // MARK: - Not retried

    func testClientErrorIsNotRetried() async {
        let (client, transport) = makeClient([.status(404), .status(200)])

        _ = try? await client.send(request: GetRequest())

        let calls = await transport.calls
        XCTAssertEqual(calls, 1)
    }

    func testOfflineIsNotRetried() async {
        let (client, transport) = makeClient([.failure(.notConnectedToInternet), .status(200)])

        _ = try? await client.send(request: GetRequest())

        let calls = await transport.calls
        XCTAssertEqual(calls, 1, "Без сети — сразу ошибка, её показывает плашка")
    }

    func testPutIsNotRetried() async {
        let (client, transport) = makeClient([.status(503), .status(200)])

        _ = try? await client.send(request: PutRequest())

        let calls = await transport.calls
        XCTAssertEqual(calls, 1)
    }

    func testPaymentIsNeverRetried() async {
        let (client, transport) = makeClient([.status(503), .status(200)])

        _ = try? await client.send(request: PaymentRequest(currencyId: "1"))

        let calls = await transport.calls
        XCTAssertEqual(calls, 1, "Повтор оплаты мог бы списать деньги дважды")
    }

    // MARK: - Delay

    func testDelayGrowsExponentially() {
        let policy = RetryPolicy(maxRetries: 2, baseDelay: .milliseconds(500), jitter: 0)

        XCTAssertEqual(policy.delay(forRetry: 1), .milliseconds(500))
        XCTAssertEqual(policy.delay(forRetry: 2), .milliseconds(1000))
    }
}

// MARK: - Doubles

private struct GetRequest: NetworkRequest {
    var endpoint: URL? { URL(string: "https://example.com/api/v1/nft/1") }
}

private struct PutRequest: NetworkRequest {
    var endpoint: URL? { URL(string: "https://example.com/api/v1/orders/1") }
    var httpMethod: HttpMethod { .put }
}

private actor TransportStub: HTTPTransport {
    enum Reply {
        case status(Int)
        case failure(URLError.Code)
    }

    private var replies: [Reply]
    private(set) var calls = 0

    init(replies: [Reply]) {
        self.replies = replies
    }

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        calls += 1
        let reply = replies.isEmpty ? .status(200) : replies.removeFirst()
        switch reply {
        case .status(let code):
            let url = request.url ?? URL(fileURLWithPath: "/")
            let response = HTTPURLResponse(
                url: url,
                statusCode: code,
                httpVersion: nil,
                headerFields: nil
            )
            return (Data("{}".utf8), response ?? URLResponse())
        case .failure(let code):
            throw URLError(code)
        }
    }
}
