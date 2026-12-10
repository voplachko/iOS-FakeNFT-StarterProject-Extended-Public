import Foundation
import Network
import Observation

@MainActor
@Observable
final class NetworkMonitor {
    private(set) var isConnected = true
    private(set) var reconnectCount = 0

    @ObservationIgnored private let updates: @Sendable () -> AsyncStream<Bool>

    init(updates: @escaping @Sendable () -> AsyncStream<Bool> = { NetworkMonitor.systemUpdates() }) {
        self.updates = updates
    }

    func run() async {
        for await connected in updates() {
            apply(connected)
        }
    }

    private func apply(_ connected: Bool) {
        guard connected != isConnected else { return }
        AppLog.connectivity.notice("Connection \(connected ? "restored" : "lost", privacy: .public)")
        isConnected = connected
        if connected {
            reconnectCount += 1
        }
    }

    nonisolated static func systemUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let task = Task {
                while !Task.isCancelled {
                    let isConnected = await NetworkMonitor.currentStatus()
                    continuation.yield(isConnected)
                    if isConnected {
                        await NetworkMonitor.waitUntilDisconnected()
                    } else {
                        try? await Task.sleep(for: Constants.offlinePollInterval)
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    nonisolated private static func currentStatus() async -> Bool {
        for await path in NWPathMonitor() {
            return path.status == .satisfied
        }
        return false
    }

    nonisolated private static func waitUntilDisconnected() async {
        for await path in NWPathMonitor() where path.status != .satisfied {
            return
        }
    }
}

private enum Constants {
    static let offlinePollInterval: Duration = .seconds(2)
}
