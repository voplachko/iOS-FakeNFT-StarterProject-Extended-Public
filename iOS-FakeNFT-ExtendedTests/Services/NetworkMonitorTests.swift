import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class NetworkMonitorTests: XCTestCase {
    private func makeMonitor(_ values: [Bool]) -> NetworkMonitor {
        NetworkMonitor(updates: {
            AsyncStream { continuation in
                values.forEach { continuation.yield($0) }
                continuation.finish()
            }
        })
    }

    func testStartsConnectedWithoutReconnects() {
        let monitor = makeMonitor([])

        XCTAssertTrue(monitor.isConnected)
        XCTAssertEqual(monitor.reconnectCount, 0)
    }

    func testGoingOfflineAndBackCountsOneReconnect() async {
        let monitor = makeMonitor([false, false, true, true])

        await monitor.run()

        XCTAssertTrue(monitor.isConnected)
        XCTAssertEqual(monitor.reconnectCount, 1, "Повторы одинакового статуса не считаются")
    }

    func testStaysOfflineWithoutReconnect() async {
        let monitor = makeMonitor([true, false])

        await monitor.run()

        XCTAssertFalse(monitor.isConnected)
        XCTAssertEqual(monitor.reconnectCount, 0)
    }
}
