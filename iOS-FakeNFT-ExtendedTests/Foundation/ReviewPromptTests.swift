import SwiftUI
import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class ReviewPromptTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suiteName = "ReviewPromptTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func policy(version: String = "1.0") -> ReviewPromptPolicy {
        ReviewPromptPolicy(defaults: defaults, appVersion: version)
    }

    // MARK: - Policy

    func testAsksOnSecondPurchaseOnly() {
        XCTAssertFalse(policy().registerPurchase(), "После первой покупки рано")
        XCTAssertTrue(policy().registerPurchase())
        XCTAssertFalse(policy().registerPurchase(), "В этой версии уже спрашивали")
    }

    func testAsksAgainInNewVersion() {
        _ = policy(version: "1.0").registerPurchase()
        _ = policy(version: "1.0").registerPurchase()

        XCTAssertTrue(policy(version: "1.1").registerPurchase())
    }

    // MARK: - Prompter

    func testPrompterShowsAlertAfterSecondPurchase() async {
        let prompter = ReviewPrompter(policy: policy(), delay: .zero)

        await prompter.purchaseCompleted()
        XCTAssertFalse(prompter.isPresented)

        await prompter.purchaseCompleted()
        XCTAssertTrue(prompter.isPresented)
    }

    func testDisabledPrompterNeverShows() async {
        let prompter = ReviewPrompter(policy: policy(), isEnabled: false, delay: .zero)

        await prompter.purchaseCompleted()
        await prompter.purchaseCompleted()

        XCTAssertFalse(prompter.isPresented)
    }

    // MARK: - Search highlight

    func testHighlightColorsEveryMatch() {
        let text = SearchMatching.highlighted("Peach peach", query: "PEACH", color: .ypBlue)

        let highlighted = text.runs.filter { $0.foregroundColor != nil }.count
        XCTAssertEqual(highlighted, 2)
    }
}
