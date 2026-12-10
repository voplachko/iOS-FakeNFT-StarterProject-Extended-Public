import Foundation

protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPTransport {
    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        try await data(for: request)
    }
}

struct RetryPolicy: Sendable {
    var maxRetries = 2
    var baseDelay: Duration = .milliseconds(500)
    var jitter: Double = 0.2

    static let `default` = RetryPolicy()
    static let none = RetryPolicy(maxRetries: 0)

    func delay(forRetry retry: Int) -> Duration {
        let exponent = Double(1 << max(0, retry - 1))
        let spread = jitter > 0 ? Double.random(in: -jitter...jitter) : 0
        return baseDelay * (exponent * (1 + spread))
    }

    func shouldRetry(_ error: Error) -> Bool {
        if error.isCancellation {
            return false
        }
        if case NetworkClientError.httpStatusCode(let code) = error {
            return code >= HTTPStatusCode.serverErrors.lowerBound || HTTPStatusCode.transient.contains(code)
        }
        if let urlError = error as? URLError {
            return Self.transientURLErrors.contains(urlError.code)
        }
        return false
    }

    private static let transientURLErrors: Set<URLError.Code> = [
        .timedOut,
        .networkConnectionLost,
        .cannotConnectToHost,
        .dnsLookupFailed,
        .badServerResponse
    ]
}
