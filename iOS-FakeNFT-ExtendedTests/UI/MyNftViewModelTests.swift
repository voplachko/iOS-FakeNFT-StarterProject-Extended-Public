import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class MyNftViewModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suiteName = "MyNftViewModelTests"

    private let nfts = [
        Nft(id: "1", name: "Lilo", images: [], rating: 3, price: 1.5, author: ""),
        Nft(id: "2", name: "April", images: [], rating: 5, price: 2.25, author: ""),
        Nft(id: "3", name: "Bella", images: [], rating: 1, price: 0.5, author: "")
    ]

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeViewModel(
        ownedIds: [String] = ["1", "2", "3"],
        service: NftServiceMock? = nil
    ) async -> MyNftViewModel {
        let profile = Profile(
            id: "1",
            name: "",
            avatar: "",
            description: "",
            website: "",
            nfts: ownedIds,
            likes: []
        )
        let store = UserStore(
            profileService: ProfileServiceStub(profile: profile),
            orderService: OrderServiceStub()
        )
        await store.load()
        return MyNftViewModel(
            userStore: store,
            nftService: service ?? NftServiceMock(nfts: nfts),
            defaults: defaults
        )
    }

    func testLoadsProfileNftsSortedByRatingByDefault() async {
        let viewModel = await makeViewModel()

        await viewModel.load()

        XCTAssertEqual(viewModel.sortOption, .rating)
        XCTAssertEqual(viewModel.sortedNfts.map(\.name), ["April", "Lilo", "Bella"])
        XCTAssertTrue(viewModel.loadingSlots.isEmpty)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
    }

    func testRequestsOnlyOwnedIds() async {
        let service = NftServiceMock(nfts: nfts)
        let viewModel = await makeViewModel(ownedIds: ["3", "1"], service: service)

        await viewModel.load()

        XCTAssertEqual(Set(viewModel.sortedNfts.map(\.id)), ["1", "3"])
    }

    func testSortByPriceAndName() async {
        let viewModel = await makeViewModel()
        await viewModel.load()

        viewModel.sortOption = .price
        XCTAssertEqual(viewModel.sortedNfts.map(\.name), ["Bella", "Lilo", "April"])

        viewModel.sortOption = .name
        XCTAssertEqual(viewModel.sortedNfts.map(\.name), ["April", "Bella", "Lilo"])
    }

    func testSortOptionIsPersisted() async {
        let first = await makeViewModel()
        first.sortOption = .price

        let second = await makeViewModel()

        XCTAssertEqual(second.sortOption, .price)
    }

    func testEmptyStateWhenProfileHasNoNfts() async {
        let service = NftServiceMock(nfts: nfts)
        let viewModel = await makeViewModel(ownedIds: [], service: service)

        await viewModel.load()

        XCTAssertTrue(viewModel.isEmpty)
        XCTAssertTrue(viewModel.sortedNfts.isEmpty)
        let requested = await service.requestedIds
        XCTAssertTrue(requested.isEmpty, "Без NFT запросов нет")
    }

    func testLoadErrorIsShownAndPlaceholdersRemoved() async {
        let viewModel = await makeViewModel(
            service: NftServiceMock(nfts: nfts, error: NetworkClientError.httpStatusCode(500))
        )

        await viewModel.load()

        XCTAssertTrue(viewModel.isErrorPresented)
        XCTAssertTrue(viewModel.loadingSlots.isEmpty)
        XCTAssertFalse(viewModel.isSkeletonVisible)
    }
}
