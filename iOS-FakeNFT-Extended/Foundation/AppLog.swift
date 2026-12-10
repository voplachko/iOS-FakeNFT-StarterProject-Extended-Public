import Foundation
import os

enum AppLog {
    static let network = Logger(subsystem: subsystem, category: "network")
    static let store = Logger(subsystem: subsystem, category: "store")
    static let connectivity = Logger(subsystem: subsystem, category: "connectivity")

    private static let subsystem = Bundle.main.bundleIdentifier ?? "FakeNFT"
}
