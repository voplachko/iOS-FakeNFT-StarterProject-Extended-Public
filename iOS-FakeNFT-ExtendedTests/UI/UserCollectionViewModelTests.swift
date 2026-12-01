import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class UserCollectionViewModelTests: XCTestCase {
    private func nft(_ id: String) -> Nft {
        Nft(id: id, name: "N\(id)", images: [], rating: 3, price: 1, author: "")
    }

    func testLoadsUserNftsInOrder() async {
        let viewModel = UserCollectionViewModel(
            nftIds: ["3", "1", "2"],
            nftService: NftServiceMock(nfts: ["1", "2", "3"].map(nft))
        )

        await viewModel.load()

        XCTAssertEqual(viewModel.slots.map(\.id), ["3", "1", "2"])
        XCTAssertTrue(viewModel.slots.allSatisfy { $0.nft != nil })
        XCTAssertFalse(viewModel.isLoading)
    }

    func testErrorRemovesPlaceholdersAndShowsAlert() async {
        let viewModel = UserCollectionViewModel(
            nftIds: ["1", "2"],
            nftService: NftServiceMock(error: NetworkClientError.httpStatusCode(500))
        )

        await viewModel.load()

        XCTAssertTrue(viewModel.slots.isEmpty)
        XCTAssertTrue(viewModel.isErrorPresented)
    }

    func testUserWithoutNftsIsEmptyAndDoesNotLoad() async {
        let nftService = NftServiceMock()
        let viewModel = UserCollectionViewModel(nftIds: [], nftService: nftService)

        await viewModel.load()

        XCTAssertTrue(viewModel.isEmpty)
        let requested = await nftService.requestedIds
        XCTAssertTrue(requested.isEmpty)
    }

    func testLoadIfNeededLoadsOnce() async {
        let nftService = NftServiceMock(nfts: [nft("1")])
        let viewModel = UserCollectionViewModel(nftIds: ["1"], nftService: nftService)

        await viewModel.loadIfNeeded()
        await viewModel.loadIfNeeded()

        let requested = await nftService.requestedIds
        XCTAssertEqual(requested.count, 1)
    }
}
