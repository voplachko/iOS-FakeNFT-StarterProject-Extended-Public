import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class FavoritesViewModelTests: XCTestCase {
    private let nfts = [
        Nft(id: "1", name: "Lilo", images: [], rating: 3, price: 1.5, author: ""),
        Nft(id: "2", name: "April", images: [], rating: 5, price: 2.25, author: ""),
        Nft(id: "3", name: "Bella", images: [], rating: 1, price: 0.5, author: "")
    ]

    private func makeViewModel(
        likes: [String] = ["1", "2"],
        profiles: ProfileServiceStub? = nil
    ) async -> (FavoritesViewModel, UserStore, ProfileServiceStub) {
        let service = profiles ?? ProfileServiceStub(profile: Profile(
            id: "1",
            name: "",
            avatar: "",
            description: "",
            website: "",
            nfts: [],
            likes: likes
        ))
        let store = UserStore(profileService: service, orderService: OrderServiceStub())
        await store.load()
        let viewModel = FavoritesViewModel(userStore: store, nftService: NftServiceMock(nfts: nfts))
        return (viewModel, store, service)
    }

    func testLoadsLikedNfts() async {
        let (viewModel, _, _) = await makeViewModel()

        await viewModel.load()

        XCTAssertEqual(Set(viewModel.nfts.map(\.id)), ["1", "2"])
        XCTAssertTrue(viewModel.loadingSlots.isEmpty)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertFalse(viewModel.isSkeletonVisible)
    }

    func testRemovingFromFavoritesHidesCardAndSendsLikes() async {
        let (viewModel, store, service) = await makeViewModel()
        await viewModel.load()

        let task = store.toggleLike("1")

        XCTAssertEqual(viewModel.nfts.map(\.id), ["2"], "Карточка пропадает сразу, до ответа сервера")
        XCTAssertFalse(store.isLiked("1"), "Общее хранилище — Каталог и счётчик профиля видят то же")
        await task?.value
        let sent = await service.sentLikes
        XCTAssertEqual(sent.last, ["2"])
    }

    func testFailedUnlikeBringsCardBack() async {
        let (viewModel, store, service) = await makeViewModel()
        await viewModel.load()
        await service.setShouldFail(true)

        await store.toggleLike("1")?.value
        await viewModel.syncWithLikes()

        XCTAssertEqual(Set(viewModel.nfts.map(\.id)), ["1", "2"])
        XCTAssertTrue(store.isSyncErrorPresented)
    }

    func testLikeElsewhereAddsCard() async {
        let (viewModel, store, _) = await makeViewModel()
        await viewModel.load()

        store.toggleLike("3")
        await viewModel.syncWithLikes()

        XCTAssertEqual(Set(viewModel.nfts.map(\.id)), ["1", "2", "3"])
    }

    func testEmptyStateWithoutLikes() async {
        let (viewModel, _, _) = await makeViewModel(likes: [])

        await viewModel.load()

        XCTAssertTrue(viewModel.isEmpty)
        XCTAssertTrue(viewModel.nfts.isEmpty)
        XCTAssertFalse(viewModel.isSkeletonVisible)
    }

    func testStoreLoadErrorIsShownAndRetryRecovers() async {
        let service = ProfileServiceStub(profile: Profile(
            id: "1",
            name: "",
            avatar: "",
            description: "",
            website: "",
            nfts: [],
            likes: ["1"]
        ))
        await service.setShouldFailLoading(true)
        let store = UserStore(profileService: service, orderService: OrderServiceStub())
        await store.load()
        let viewModel = FavoritesViewModel(userStore: store, nftService: NftServiceMock(nfts: nfts))

        await viewModel.load()

        XCTAssertTrue(viewModel.isErrorPresented, "Без общего хранилища — алерт, а не пустой экран")

        await service.setShouldFailLoading(false)
        viewModel.isErrorPresented = false
        await viewModel.load()

        XCTAssertFalse(viewModel.isErrorPresented)
        XCTAssertEqual(viewModel.nfts.map(\.id), ["1"])
    }

    // MARK: - Undo

    func testUndoRemovalBringsCardBack() async {
        let (viewModel, store, service) = await makeViewModel()
        await viewModel.load()
        let lilo = viewModel.nfts.first { $0.id == "1" }!

        store.toggleLike("1")
        viewModel.didRemove(lilo)

        XCTAssertNotNil(viewModel.undoItem)
        XCTAssertEqual(viewModel.nfts.map(\.id), ["2"])

        await viewModel.undoRemoval()
        await viewModel.syncWithLikes()

        XCTAssertTrue(store.isLiked("1"))
        XCTAssertEqual(Set(viewModel.nfts.map(\.id)), ["1", "2"])
        let sent = await service.sentLikes
        XCTAssertEqual(sent.last, ["1", "2"])
    }
}
