import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class UserCardViewModelTests: XCTestCase {
    private func user(
        _ id: String,
        name: String,
        nfts: [String] = []
    ) -> User {
        User(id: id, name: name, avatar: "", description: "", website: "", nfts: nfts, rating: 1)
    }

    func testShowsPassedUserAndRefreshesFromServer() async {
        let stale = user("1", name: "Old name", nfts: ["a"])
        let fresh = user("1", name: "New name", nfts: ["a", "b"])
        let viewModel = UserCardViewModel(user: stale, usersService: UsersServiceMock(users: [fresh]))

        XCTAssertEqual(viewModel.user.name, "Old name")
        await viewModel.refreshIfNeeded()

        XCTAssertEqual(viewModel.user.name, "New name")
        XCTAssertEqual(viewModel.nftCount, 2)
    }

    func testRefreshErrorKeepsPassedUser() async {
        let passed = user("1", name: "Alex", nfts: ["a"])
        let viewModel = UserCardViewModel(
            user: passed,
            usersService: UsersServiceMock(error: NetworkClientError.httpStatusCode(500))
        )

        await viewModel.refreshIfNeeded()

        XCTAssertEqual(viewModel.user, passed)
    }
}
