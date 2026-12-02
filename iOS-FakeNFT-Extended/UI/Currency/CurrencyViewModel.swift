import Foundation
import Observation

@MainActor
@Observable
final class CurrencyViewModel {
    enum PaymentState: Equatable {
        case idle
        case paying
        case succeeded
        case failed(PaymentFailure)
    }

    enum PaymentFailure: Equatable {
        case declined
        case network
        case cartNotCleared
    }

    // MARK: - State

    private(set) var currencies: [Currency] = []
    private(set) var isLoading = false
    private(set) var selectedCurrencyId: String?
    private(set) var paymentState: PaymentState = .idle
    var loadError: Error?

    var canPay: Bool {
        selectedCurrencyId != nil && paymentState != .paying
    }

    var isPaying: Bool {
        paymentState == .paying
    }

    var isPaymentSucceeded: Bool {
        paymentState == .succeeded
    }

    var isSuccessPresented: Bool {
        get { paymentState == .succeeded }
        set {
            if !newValue, paymentState == .succeeded {
                paymentState = .idle
            }
        }
    }

    var isLoadErrorPresented: Bool {
        get { loadError != nil }
        set { if !newValue { loadError = nil } }
    }

    var isPaymentErrorPresented: Bool {
        get {
            if case .failed = paymentState { return true }
            return false
        }
        set {
            if !newValue, case .failed = paymentState {
                paymentState = .idle
            }
        }
    }

    var paymentErrorTitle: String {
        guard isCartClearingPending else {
            return NSLocalizedString("Payment.failed", comment: "")
        }
        return NSLocalizedString("Payment.cartNotCleared", comment: "")
    }

    @ObservationIgnored private let currencyService: CurrencyService
    @ObservationIgnored private let userStore: UserStore
    @ObservationIgnored private var hasLoaded = false
    @ObservationIgnored private var isCartClearingPending = false

    // MARK: - Init

    init(currencyService: CurrencyService, userStore: UserStore) {
        self.currencyService = currencyService
        self.userStore = userStore
    }

    // MARK: - Loading

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load()
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            currencies = try await currencyService.loadCurrencies()
            hasLoaded = true
        } catch {
            guard !error.isCancellation else { return }
            loadError = error
        }
    }

    // MARK: - Actions

    func select(_ currency: Currency) {
        guard !isPaying else { return }
        selectedCurrencyId = currency.id
    }

    func isSelected(_ currency: Currency) -> Bool {
        selectedCurrencyId == currency.id
    }

    func pay() async {
        guard canPay, let currencyId = selectedCurrencyId else { return }
        paymentState = .paying
        guard !isCartClearingPending else {
            await clearCart()
            return
        }

        do {
            let result = try await currencyService.pay(currencyId: currencyId)
            guard result.success else {
                paymentState = .failed(.declined)
                return
            }
        } catch {
            paymentState = error.isCancellation ? .idle : .failed(.network)
            return
        }
        isCartClearingPending = true
        await clearCart()
    }

    func retryPayment() async {
        if paymentState != .paying {
            paymentState = .idle
        }
        await pay()
    }

    // MARK: - Private

    private func clearCart() async {
        do {
            try await userStore.clearCart()
            isCartClearingPending = false
            paymentState = .succeeded
        } catch {
            paymentState = error.isCancellation ? .idle : .failed(.cartNotCleared)
        }
    }
}
