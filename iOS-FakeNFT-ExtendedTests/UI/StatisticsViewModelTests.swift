import XCTest
@testable import iOS_FakeNFT_Extended

private actor OverlappingUsersService: UsersService {
    private let pages: [[User]]
    private(set) var requestedPages: [Int] = []

    init(pages: [[User]]) {
        self.pages = pages
    }

    func loadUsers(
        page: Int,
        size: Int,
        sortBy: SortQuery?
    ) async throws -> [User] {
        requestedPages.append(page)
        return page < pages.count ? pages[page] : []
    }

    func loadUser(id: String) async throws -> User {
        throw NetworkClientError.httpStatusCode(HTTPStatusCode.notFound)
    }
}

@MainActor
final class StatisticsViewModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suiteName = "StatisticsViewModelTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func user(_ id: String, rating: Int = 1) -> User {
        User(id: id, name: id, avatar: "", description: "", website: "", nfts: [], rating: rating)
    }

    private func makeViewModel(_ service: UsersService, pageSize: Int = 3) -> StatisticsViewModel {
        StatisticsViewModel(usersService: service, pageSize: pageSize, prefetchDistance: 1, defaults: defaults)
    }

    func testFirstPageIsLoadedSortedByRatingByDefault() async {
        let viewModel = makeViewModel(UsersServiceMock())

        await viewModel.loadFirstPageIfNeeded()

        XCTAssertEqual(viewModel.sortOption, .rating)
        XCTAssertEqual(viewModel.users.map(\.rating), [71, 61, 51])
        XCTAssertTrue(viewModel.hasMorePages)
        XCTAssertFalse(viewModel.isLoading)
    }

    func testNextPagesAreAppendedInOrder() async {
        let mock = UsersServiceMock()
        let viewModel = makeViewModel(mock)
        await viewModel.loadFirstPageIfNeeded()

        await viewModel.loadNextPage()
        await viewModel.loadNextPage()

        XCTAssertEqual(viewModel.users.map(\.rating), [71, 61, 51, 45, 35, 23, 11])
        XCTAssertFalse(viewModel.hasMorePages, "Последняя страница неполная — больше страниц нет")
        let pages = await mock.requestedPages
        XCTAssertEqual(pages, [0, 1, 2])
    }

    func testNoRequestsAfterLastPage() async {
        let mock = UsersServiceMock()
        let viewModel = makeViewModel(mock, pageSize: 10)
        await viewModel.loadFirstPageIfNeeded()
        XCTAssertFalse(viewModel.hasMorePages)

        await viewModel.loadNextPage()

        let pages = await mock.requestedPages
        XCTAssertEqual(pages, [0])
    }

    func testParallelRequestsForSamePageAreIgnored() async {
        let mock = UsersServiceMock(delay: .milliseconds(50))
        let viewModel = makeViewModel(mock)
        await viewModel.loadFirstPageIfNeeded()

        async let first: Void = viewModel.loadNextPage()
        async let second: Void = viewModel.loadNextPage()
        _ = await (first, second)

        let pages = await mock.requestedPages
        XCTAssertEqual(pages, [0, 1], "Страница 1 запрошена один раз")
        XCTAssertEqual(viewModel.users.count, 6)
    }

    func testDuplicatesFromServerAreSkipped() async {
        let service = OverlappingUsersService(pages: [
            [user("a"), user("b"), user("c")],
            [user("c"), user("d"), user("e")]
        ])
        let viewModel = makeViewModel(service)
        await viewModel.loadFirstPageIfNeeded()

        await viewModel.loadNextPage()

        XCTAssertEqual(viewModel.users.map(\.id), ["a", "b", "c", "d", "e"])
    }

    func testChangingSortResetsToFirstPageAndIsPersisted() async {
        let mock = UsersServiceMock()
        let viewModel = makeViewModel(mock)
        await viewModel.loadFirstPageIfNeeded()
        await viewModel.loadNextPage()

        viewModel.sortOption = .name
        await viewModel.loadFirstPageIfNeeded()

        XCTAssertEqual(viewModel.users.map(\.name), ["Alex", "Alla", "Bill"])
        XCTAssertTrue(viewModel.hasMorePages)
        let pages = await mock.requestedPages
        XCTAssertEqual(pages.last, 0)

        let restored = makeViewModel(UsersServiceMock())
        XCTAssertEqual(restored.sortOption, .name)
    }

    func testLoadFirstPageIfNeededDoesNotReloadSameSort() async {
        let mock = UsersServiceMock()
        let viewModel = makeViewModel(mock)

        await viewModel.loadFirstPageIfNeeded()
        await viewModel.loadFirstPageIfNeeded()

        let pages = await mock.requestedPages
        XCTAssertEqual(pages, [0])
    }

    func testLoadMoreIsTriggeredNearTheEnd() async {
        let mock = UsersServiceMock()
        let viewModel = makeViewModel(mock)
        await viewModel.loadFirstPageIfNeeded()

        await viewModel.loadMoreIfNeeded(after: viewModel.users[0])
        var pages = await mock.requestedPages
        XCTAssertEqual(pages, [0], "Первая строка — рано догружать")

        await viewModel.loadMoreIfNeeded(after: viewModel.users[2])
        pages = await mock.requestedPages
        XCTAssertEqual(pages, [0, 1])
    }

    func testPlaceFollowsListOrder() async {
        let viewModel = makeViewModel(UsersServiceMock())
        await viewModel.loadFirstPageIfNeeded()

        XCTAssertEqual(viewModel.place(of: viewModel.users[0]), 1)
        XCTAssertEqual(viewModel.place(of: viewModel.users[2]), 3)
    }

    func testFirstPageErrorIsShown() async {
        let viewModel = makeViewModel(UsersServiceMock(error: NetworkClientError.httpStatusCode(500)))

        await viewModel.loadFirstPageIfNeeded()

        XCTAssertTrue(viewModel.isErrorPresented)
        XCTAssertTrue(viewModel.users.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
    }
}
