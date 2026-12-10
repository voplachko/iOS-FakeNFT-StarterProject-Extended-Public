import XCTest
@testable import iOS_FakeNFT_Extended

final class UsersServiceTests: XCTestCase {
    private let usersJSON = """
    [
      {"name": "Alex", "avatar": "", "description": "", "website": "", "nfts": ["1"], "rating": "51", "id": "a"},
      {"name": "Bill", "avatar": "", "description": "", "website": "", "nfts": [], "rating": "35", "id": "b"}
    ]
    """

    private func queryItems(_ url: URL?) -> [String: String] {
        let items = url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    func testUsersRequestHasPaginationAndSort() {
        let request = UsersRequest(page: 2, size: 10, sortBy: SortQuery(field: "rating", direction: .descending))

        XCTAssertEqual(request.endpoint?.path, "/api/v1/users")
        XCTAssertEqual(queryItems(request.endpoint), ["page": "2", "size": "10", "sortBy": "rating,desc"])
    }

    func testUsersRequestWithoutSort() {
        let request = UsersRequest(page: 0, size: 25, sortBy: nil)

        XCTAssertEqual(queryItems(request.endpoint), ["page": "0", "size": "25"])
    }

    func testStatisticsSortOptionsMapToServerSort() {
        XCTAssertEqual(StatisticsSortOption.rating.sortQuery.value, "rating,desc")
        XCTAssertEqual(StatisticsSortOption.name.sortQuery.value, "name,asc")
    }

    func testLoadUsersSendsQueryAndDecodesStringRating() async throws {
        let client = RoutingNetworkClientStub(routes: ["/api/v1/users": usersJSON])
        let service = UsersServiceImpl(networkClient: client)

        let users = try await service.loadUsers(
            page: 1,
            size: 2,
            sortBy: StatisticsSortOption.name.sortQuery
        )

        XCTAssertEqual(users.map(\.id), ["a", "b"])
        XCTAssertEqual(users.first?.rating, 51)
        let urls = await client.requestedURLs
        XCTAssertEqual(queryItems(urls.first), ["page": "1", "size": "2", "sortBy": "name,asc"])
    }

    func testLoadUserById() async throws {
        let json = """
        {
            "name": "Alex", "avatar": "", "description": "", "website": "",
            "nfts": [], "rating": "51", "id": "a"
        }
        """
        let client = RoutingNetworkClientStub(routes: ["/api/v1/users/a": json])

        let user = try await UsersServiceImpl(networkClient: client).loadUser(id: "a")

        XCTAssertEqual(user.name, "Alex")
    }

    func testMockPaginatesSortedUsers() async throws {
        let mock = UsersServiceMock()
        let sort = StatisticsSortOption.rating.sortQuery

        let first = try await mock.loadUsers(page: 0, size: 3, sortBy: sort)
        let second = try await mock.loadUsers(page: 1, size: 3, sortBy: sort)
        let beyond = try await mock.loadUsers(page: 10, size: 3, sortBy: sort)

        XCTAssertEqual(first.map(\.rating), [71, 61, 51])
        XCTAssertEqual(second.map(\.rating), [45, 35, 23])
        XCTAssertTrue(beyond.isEmpty)
    }
}
