import Foundation

protocol CurrencyService: Sendable {
    func loadCurrencies() async throws -> [Currency]
    func pay(currencyId: String) async throws -> PaymentResult
}

// MARK: - Implementation

actor CurrencyServiceImpl: CurrencyService {
    private let networkClient: NetworkClient

    init(networkClient: NetworkClient) {
        self.networkClient = networkClient
    }

    func loadCurrencies() async throws -> [Currency] {
        try await networkClient.send(request: CurrenciesRequest())
    }

    func pay(currencyId: String) async throws -> PaymentResult {
        try await networkClient.send(request: PaymentRequest(currencyId: currencyId))
    }
}

// MARK: - Mock

#if DEBUG
actor CurrencyServiceMock: CurrencyService {
    private let currencies: [Currency]
    private let isPaymentSuccessful: Bool
    private let error: Error?
    private let paymentError: Error?
    private let delay: Duration
    private(set) var paidCurrencyIds: [String] = []

    init(
        currencies: [Currency] = Currency.previews,
        isPaymentSuccessful: Bool = true,
        error: Error? = nil,
        paymentError: Error? = nil,
        delay: Duration = .zero
    ) {
        self.currencies = currencies
        self.isPaymentSuccessful = isPaymentSuccessful
        self.error = error
        self.paymentError = paymentError
        self.delay = delay
    }

    func loadCurrencies() async throws -> [Currency] {
        try await simulateNetwork()
        return currencies
    }

    func pay(currencyId: String) async throws -> PaymentResult {
        paidCurrencyIds.append(currencyId)
        try await simulateNetwork()
        if let paymentError {
            throw paymentError
        }
        return PaymentResult(
            id: currencyId,
            success: isPaymentSuccessful,
            orderId: Order.preview.id
        )
    }

    private func simulateNetwork() async throws {
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        if let error {
            throw error
        }
    }
}
#endif
