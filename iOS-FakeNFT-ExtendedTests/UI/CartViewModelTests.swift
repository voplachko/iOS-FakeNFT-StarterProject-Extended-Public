import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class CartViewModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suiteName = "CartViewModelTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private let nfts = [
        Nft(id: "10", name: "Lilo", images: [], rating: 3, price: 1.5, author: ""),
        Nft(id: "11", name: "April", images: [], rating: 5, price: 2.25, author: ""),
        Nft(id: "12", name: "Bella", images: [], rating: 1, price: 0.5, author: "")
    ]

    private func makeViewModel(
        orders: OrderServiceStub = OrderServiceStub()
    ) async -> (CartViewModel, UserStore) {
        let store = UserStore(profileService: ProfileServiceStub(), orderService: orders)
        await store.load()
        let viewModel = CartViewModel(
            userStore: store,
            nftService: NftServiceMock(nfts: nfts),
            defaults: defaults
        )
        return (viewModel, store)
    }

    func testLoadShowsCartNftsWithCountAndTotal() async {
        let (viewModel, _) = await makeViewModel()

        await viewModel.load()

        XCTAssertEqual(viewModel.nftCount, 2)
        XCTAssertEqual(viewModel.totalPrice, 3.75, accuracy: 0.001)
        XCTAssertTrue(viewModel.loadingSlots.isEmpty)
        XCTAssertFalse(viewModel.isEmpty)
    }

    func testDefaultSortIsByName() async {
        let (viewModel, _) = await makeViewModel()
        await viewModel.load()

        XCTAssertEqual(viewModel.sortOption, .name)
        XCTAssertEqual(viewModel.sortedNfts.map(\.name), ["April", "Lilo"])
    }

    func testSortByPriceAndRatingIsPersisted() async {
        let (viewModel, store) = await makeViewModel()
        await viewModel.load()

        viewModel.sortOption = .price
        XCTAssertEqual(viewModel.sortedNfts.map(\.id), ["10", "11"])

        viewModel.sortOption = .rating
        XCTAssertEqual(viewModel.sortedNfts.map(\.id), ["11", "10"])

        let restored = CartViewModel(userStore: store, nftService: NftServiceMock(), defaults: defaults)
        XCTAssertEqual(restored.sortOption, .rating)
    }

    func testCountAndTotalUpdateRightAfterRemoval() async {
        let orders = OrderServiceStub()
        let (viewModel, _) = await makeViewModel(orders: orders)
        await viewModel.load()
        let april = viewModel.sortedNfts[0]

        viewModel.remove(april)

        XCTAssertEqual(viewModel.nftCount, 1, "Строка пропадает сразу, до ответа сервера")
        XCTAssertEqual(viewModel.totalPrice, 1.5, accuracy: 0.001)
        XCTAssertEqual(viewModel.sortedNfts.map(\.id), ["10"])
    }

    func testRemovingLastNftMakesCartEmpty() async {
        let orders = OrderServiceStub(nfts: ["12"])
        let (viewModel, store) = await makeViewModel(orders: orders)
        await viewModel.load()

        await store.toggleCart("12")?.value

        XCTAssertTrue(viewModel.isEmpty)
        XCTAssertEqual(viewModel.nftCount, 0)
        XCTAssertEqual(viewModel.totalPrice, 0)
    }

    func testNftAddedOnAnotherTabIsLoadedOnSync() async {
        let (viewModel, store) = await makeViewModel()
        await viewModel.load()

        await store.toggleCart("12")?.value
        await viewModel.syncWithCart()

        XCTAssertEqual(viewModel.nftCount, 3)
        XCTAssertEqual(viewModel.totalPrice, 4.25, accuracy: 0.001)
    }

    func testLoadRefreshesOrderFromServer() async {
        let orders = OrderServiceStub()
        let (viewModel, _) = await makeViewModel(orders: orders)
        await orders.setServerNfts(["12"])

        await viewModel.load()

        XCTAssertEqual(viewModel.sortedNfts.map(\.id), ["12"])
        XCTAssertEqual(viewModel.totalPrice, 0.5, accuracy: 0.001)
    }

    func testLoadErrorIsShown() async {
        let orders = OrderServiceStub()
        let (viewModel, _) = await makeViewModel(orders: orders)
        await orders.setShouldFail(true)

        await viewModel.load()

        XCTAssertTrue(viewModel.isErrorPresented)
        XCTAssertFalse(viewModel.isLoading)
    }

    func testLoaderIsVisibleWhileStoreIsStillLoading() {
        let store = UserStore(profileService: ProfileServiceStub(), orderService: OrderServiceStub())
        let viewModel = CartViewModel(userStore: store, nftService: NftServiceMock(nfts: nfts), defaults: defaults)

        XCTAssertTrue(viewModel.isSkeletonVisible)
        XCTAssertFalse(viewModel.isEmpty, "Пока данные не пришли, «Корзина пуста» не показывается")
    }

    func testLoaderIsHiddenForEmptyCart() async {
        let (viewModel, store) = await makeViewModel(orders: OrderServiceStub(nfts: []))
        await viewModel.load()

        XCTAssertFalse(viewModel.isSkeletonVisible)
        XCTAssertTrue(viewModel.isEmpty)
        XCTAssertEqual(store.loadState, .loaded)
    }

    // MARK: - Undo

    func testRemovalShowsUndoAndUndoReturnsNft() async {
        let orders = OrderServiceStub()
        let (viewModel, store) = await makeViewModel(orders: orders)
        await viewModel.load()
        let lilo = viewModel.sortedNfts.first { $0.id == "10" }!

        viewModel.remove(lilo)

        XCTAssertEqual(viewModel.undoItem?.title, "Lilo")
        XCTAssertEqual(viewModel.undoItem?.subtitle, NSLocalizedString("Cart.removedTitle", comment: ""))
        XCTAssertFalse(store.isInCart("10"))

        await viewModel.undoRemoval()
        await viewModel.syncWithCart()

        XCTAssertTrue(store.isInCart("10"))
        XCTAssertEqual(Set(viewModel.sortedNfts.map(\.id)), ["10", "11"])
        let sent = await orders.sentNfts
        XCTAssertEqual(sent.suffix(2), [["11"], ["10", "11"]], "Удаление и возврат — два PUT по очереди")
    }

    func testUndoTwiceDoesNothingMore() async {
        let orders = OrderServiceStub()
        let (viewModel, _) = await makeViewModel(orders: orders)
        await viewModel.load()
        viewModel.remove(viewModel.sortedNfts[0])
        await viewModel.undoRemoval()
        let sentAfterUndo = await orders.sentNfts.count

        await viewModel.undoRemoval()

        let sent = await orders.sentNfts.count
        XCTAssertEqual(sent, sentAfterUndo)
    }
}
