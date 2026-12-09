import SwiftUI
import UIKit

// MARK: - Page

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isActive: Bool
    let isTextHidden: Bool
    let zoom: CGFloat
    let parallax: CGFloat
    let topInset: CGFloat
    let pageCount: Int
    let onAdjust: (AccessibilityAdjustmentDirection) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isTitleShown = false
    @State private var isMessageShown = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            background
                .scaleEffect(zoom)
                .offset(x: parallax)
                .accessibilityHidden(true)

            LinearGradient(
                stops: [
                    .init(color: .ypBlackUniversal.opacity(Constants.scrimOpacity), location: 0),
                    .init(color: .ypBlackUniversal.opacity(Constants.scrimOpacity / 2), location: 0.35),
                    .init(color: .clear, location: 0.65)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .accessibilityHidden(true)

            text
                .padding(.horizontal, Spacing.x4)
                .padding(.top, topInset)
                .opacity(isTextHidden ? 0 : 1)
        }
        .accessibilityHidden(!isActive)
        .onChange(of: isActive, initial: true) { _, isActive in
            revealText(isActive)
        }
    }

    @ViewBuilder
    private var background: some View {
        if let image = UIImage(named: page.imageName) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            LinearGradient(
                colors: Constants.fallbackColors[page.id % Constants.fallbackColors.count],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: Spacing.x3) {
            Text(page.title)
                .ypFont(.bold32)
                .foregroundStyle(.ypWhiteUniversal)
                .opacity(isTitleShown ? 1 : 0)
                .offset(y: isTitleShown || reduceMotion ? 0 : Constants.textRiseOffset)
                .accessibilityAddTraits(.isHeader)
            Text(page.message)
                .ypFont(.regular15)
                .foregroundStyle(.ypWhiteUniversal)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(isMessageShown ? 1 : 0)
                .offset(y: isMessageShown || reduceMotion ? 0 : Constants.textRiseOffset)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .shadow(color: .ypBlackUniversal.opacity(Constants.textShadowOpacity), radius: Constants.textShadowRadius)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(String(
            format: NSLocalizedString("Onboarding.pageValue", comment: ""),
            page.id + 1,
            pageCount
        )))
        .accessibilityAdjustableAction(onAdjust)
    }

    private func revealText(_ isActive: Bool) {
        guard isActive else {
            isTitleShown = false
            isMessageShown = false
            return
        }
        withAnimation(.easeOut(duration: Constants.textDuration).delay(Constants.titleDelay)) {
            isTitleShown = true
        }
        withAnimation(.easeOut(duration: Constants.textDuration).delay(Constants.messageDelay)) {
            isMessageShown = true
        }
    }
}

// MARK: - Progress

struct OnboardingProgressBar: View {
    let count: Int
    let progress: (Int) -> Double

    var body: some View {
        HStack(spacing: Spacing.x2) {
            ForEach(0..<count, id: \.self) { segment in
                Capsule()
                    .fill(Color.ypWhiteUniversal.opacity(Constants.trackOpacity))
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(Color.ypWhiteUniversal)
                                .frame(width: proxy.size.width * progress(segment))
                        }
                    }
                    .frame(height: Constants.barHeight)
            }
        }
    }
}

// MARK: - Constants

private enum Constants {
    static let scrimOpacity: Double = 0.6
    static let textRiseOffset: CGFloat = 16
    static let textDuration: TimeInterval = 0.5
    static let titleDelay: TimeInterval = 0.1
    static let messageDelay: TimeInterval = 0.22
    static let textShadowOpacity: Double = 0.35
    static let textShadowRadius: CGFloat = 8
    static let trackOpacity: Double = 0.35
    static let barHeight: CGFloat = 4
    static let fallbackColors: [[Color]] = [
        [.ypBlue, .ypBlackUniversal],
        [.ypGreen, .ypBlackUniversal],
        [.ypRed, .ypBlackUniversal]
    ]
}
