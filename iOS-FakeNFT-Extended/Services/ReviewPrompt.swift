import Foundation
import Observation

struct ReviewPromptPolicy {
    static let purchasesKey = "review.purchases"
    static let promptedVersionKey = "review.promptedVersion"
    static let requiredPurchases = 2

    let defaults: UserDefaults
    let appVersion: String

    static var standard: ReviewPromptPolicy {
        ReviewPromptPolicy(
            defaults: .standard,
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        )
    }

    func registerPurchase() -> Bool {
        let purchases = defaults.integer(forKey: Self.purchasesKey) + 1
        defaults.set(purchases, forKey: Self.purchasesKey)
        guard
            purchases >= Self.requiredPurchases,
            defaults.string(forKey: Self.promptedVersionKey) != appVersion
        else { return false }
        defaults.set(appVersion, forKey: Self.promptedVersionKey)
        return true
    }
}

@MainActor
@Observable
final class ReviewPrompter {
    var isPresented = false

    @ObservationIgnored private let policy: ReviewPromptPolicy
    @ObservationIgnored private let isEnabled: Bool
    @ObservationIgnored private let delay: Duration

    init(
        policy: ReviewPromptPolicy = .standard,
        isEnabled: Bool = true,
        delay: Duration = .milliseconds(700)
    ) {
        self.policy = policy
        self.isEnabled = isEnabled
        self.delay = delay
    }

    func purchaseCompleted() async {
        guard isEnabled, policy.registerPurchase() else { return }
        try? await Task.sleep(for: delay)
        guard !Task.isCancelled else { return }
        isPresented = true
    }
}
