import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class RouterTests: XCTestCase {
    private let user = User(id: "1", name: "Alex", avatar: "", description: "", website: "", nfts: ["a"], rating: 1)

    func testPushAppendsRoutesInOrder() {
        let router = Router()

        router.push(.user(user))
        router.push(.userCollection(nftIds: user.nfts))

        XCTAssertEqual(router.path, [.user(user), .userCollection(nftIds: ["a"])])
    }

    func testPopRemovesLastRoute() {
        let router = Router()
        router.push(.payment)
        router.push(.website(URL(string: "https://example.com")!))

        router.pop()

        XCTAssertEqual(router.path, [.payment])
    }

    func testPopToRootClearsPath() {
        let router = Router()
        router.push(.payment)
        router.push(.website(URL(string: "https://example.com")!))

        router.popToRoot()

        XCTAssertTrue(router.path.isEmpty)
    }

    func testPopOnEmptyPathIsSafe() {
        let router = Router()
        router.pop()
        XCTAssertTrue(router.path.isEmpty)
    }

    func testOpenCatalogSelectsCatalogTab() {
        let navigator = TabNavigator()
        navigator.selectedTab = .cart

        navigator.openCatalog()

        XCTAssertEqual(navigator.selectedTab, .catalog)
        XCTAssertEqual(navigator.catalogRequests, 1)
    }
}
