import Foundation

struct OnboardingPage: Identifiable, Equatable, Sendable {
    let id: Int
    let imageName: String
    let titleKey: String
    let messageKey: String

    var title: String {
        NSLocalizedString(titleKey, comment: "")
    }

    var message: String {
        NSLocalizedString(messageKey, comment: "")
    }
}

extension OnboardingPage {
    static let all: [OnboardingPage] = [
        OnboardingPage(
            id: 0,
            imageName: "onboarding1",
            titleKey: "Onboarding.explore.title",
            messageKey: "Onboarding.explore.message"
        ),
        OnboardingPage(
            id: 1,
            imageName: "onboarding2",
            titleKey: "Onboarding.collect.title",
            messageKey: "Onboarding.collect.message"
        ),
        OnboardingPage(
            id: 2,
            imageName: "onboarding3",
            titleKey: "Onboarding.compete.title",
            messageKey: "Onboarding.compete.message"
        )
    ]
}
