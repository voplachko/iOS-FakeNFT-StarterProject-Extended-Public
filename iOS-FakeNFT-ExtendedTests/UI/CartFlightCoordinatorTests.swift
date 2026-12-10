import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class CartFlightCoordinatorTests: XCTestCase {
    private let frame = CGRect(x: 16, y: 300, width: 108, height: 108)

    func testLaunchShowsBubbleAndStartsFlight() {
        let coordinator = CartFlightCoordinator()

        coordinator.launch(imageURL: nil, from: frame)

        XCTAssertTrue(coordinator.isBubbleVisible)
        XCTAssertEqual(coordinator.flights.count, 1)
        XCTAssertEqual(coordinator.flights.first?.startFrame, frame)
    }

    func testLandingRemovesFlightAndCountsLanding() throws {
        let coordinator = CartFlightCoordinator()
        coordinator.launch(imageURL: nil, from: frame)
        let flight = try XCTUnwrap(coordinator.flights.first)

        coordinator.land(flight)
        coordinator.land(flight)

        XCTAssertTrue(coordinator.flights.isEmpty)
        XCTAssertEqual(coordinator.landings, 1, "Повторное приземление того же полёта не считается")
    }

    func testFlightWithoutKnownFrameIsIgnored() {
        let coordinator = CartFlightCoordinator()

        coordinator.launch(imageURL: nil, from: .zero)

        XCTAssertTrue(coordinator.flights.isEmpty)
        XCTAssertFalse(coordinator.isBubbleVisible)
    }

    func testBubbleHidesAfterLastLanding() async throws {
        let coordinator = CartFlightCoordinator(bubbleLingering: .milliseconds(10))
        coordinator.launch(imageURL: nil, from: frame)
        coordinator.launch(imageURL: nil, from: frame)
        let first = try XCTUnwrap(coordinator.flights.first)

        coordinator.land(first)
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertTrue(coordinator.isBubbleVisible, "Пока летит второй NFT, кнопка остаётся")

        let second = try XCTUnwrap(coordinator.flights.first)
        coordinator.land(second)
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertFalse(coordinator.isBubbleVisible)
    }
}
