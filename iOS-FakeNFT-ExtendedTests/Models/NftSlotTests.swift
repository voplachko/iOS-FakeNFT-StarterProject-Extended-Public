import XCTest
@testable import iOS_FakeNFT_Extended

final class NftSlotTests: XCTestCase {
    private func nft(_ id: String) -> Nft {
        Nft(id: id, name: "N\(id)", images: [], rating: 3, price: 1, author: "")
    }

    func testPlaceholdersForNewIds() {
        let slots = NftSlot.placeholders(for: ["1", "2"])
        XCTAssertEqual(slots, [.loading(id: "1"), .loading(id: "2")])
    }

    func testPlaceholdersKeepAlreadyLoadedNfts() {
        let current: [NftSlot] = [.loaded(nft("1")), .loading(id: "2")]

        let slots = NftSlot.placeholders(for: ["3", "1"], keeping: current)

        XCTAssertEqual(slots, [.loading(id: "3"), .loaded(nft("1"))])
    }
}
