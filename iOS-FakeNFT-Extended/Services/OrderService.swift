import Foundation

protocol OrderService: Sendable {
    func loadOrder() async throws -> Order
    func updateOrder(nfts: [String]) async throws -> Order
}

// MARK: - Implementation

actor OrderServiceImpl: OrderService {
    private let networkClient: NetworkClient

    init(networkClient: NetworkClient) {
        self.networkClient = networkClient
    }

    func loadOrder() async throws -> Order {
        try await networkClient.send(request: OrderRequest())
    }

    func updateOrder(nfts: [String]) async throws -> Order {
        try await networkClient.send(request: OrderUpdateRequest(nfts: nfts))
    }
}

// MARK: - Mock

#if DEBUG
actor OrderServiceMock: OrderService {
    private var order: Order

    init(order: Order = .preview) {
        self.order = order
    }

    func loadOrder() async throws -> Order {
        order
    }

    func updateOrder(nfts: [String]) async throws -> Order {
        order = Order(id: order.id, nfts: nfts)
        return order
    }
}
#endif
