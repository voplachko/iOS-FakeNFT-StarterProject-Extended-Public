import Foundation

protocol UsersService: Sendable {
    func loadUsers(
        page: Int,
        size: Int,
        sortBy: SortQuery?
    ) async throws -> [User]
    func loadUser(id: String) async throws -> User
}

extension StatisticsSortOption {
    var sortQuery: SortQuery {
        switch self {
        case .name: SortQuery(field: "name", direction: .ascending)
        case .rating: SortQuery(field: "rating", direction: .descending)
        }
    }
}

// MARK: - Implementation

actor UsersServiceImpl: UsersService {
    private let networkClient: NetworkClient

    init(networkClient: NetworkClient) {
        self.networkClient = networkClient
    }

    func loadUsers(
        page: Int,
        size: Int,
        sortBy: SortQuery?
    ) async throws -> [User] {
        let request = UsersRequest(
            page: page,
            size: size,
            sortBy: sortBy
        )
        return try await networkClient.send(request: request)
    }

    func loadUser(id: String) async throws -> User {
        try await networkClient.send(request: UserRequest(id: id))
    }
}

// MARK: - Mock

#if DEBUG
actor UsersServiceMock: UsersService {
    private let users: [User]
    private let error: Error?
    private let delay: Duration
    private(set) var requestedPages: [Int] = []

    init(
        users: [User] = User.previews,
        error: Error? = nil,
        delay: Duration = .zero
    ) {
        self.users = users
        self.error = error
        self.delay = delay
    }

    func loadUsers(
        page: Int,
        size: Int,
        sortBy: SortQuery?
    ) async throws -> [User] {
        requestedPages.append(page)
        try await simulateNetwork()
        let sorted: [User]
        if let sortBy {
            sorted = sort(sortBy)
        } else {
            sorted = users
        }
        let start = page * size
        guard start < sorted.count else { return [] }
        return Array(sorted[start..<min(start + size, sorted.count)])
    }

    func loadUser(id: String) async throws -> User {
        try await simulateNetwork()
        guard let user = users.first(where: { $0.id == id }) else {
            throw NetworkClientError.httpStatusCode(HTTPStatusCode.notFound)
        }
        return user
    }

    private func sort(_ query: SortQuery) -> [User] {
        switch query.field {
        case "rating":
            users.sorted { query.direction == .descending ? $0.rating > $1.rating : $0.rating < $1.rating }
        default:
            users.sorted {
                let order = $0.name.localizedStandardCompare($1.name)
                return query.direction == .descending ? order == .orderedDescending : order == .orderedAscending
            }
        }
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
