import SwiftUI
import UIKit

enum OnboardingStorage {
    static let completedKey = "onboarding.completed"
}

struct OnboardingView: View {
    let isStarted: Bool
    let onExitStarted: () -> Void
    let onFinished: () -> Void

    @State private var viewModel = OnboardingViewModel(hasStarted: false)
    @State private var dragOffset: CGFloat = 0
    @State private var pressStartedAt: Date?
    @State private var isDragging = false
    @State private var isChromeHidden = false
    @State private var isExiting = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled

    var body: some View {
        GeometryReader { proxy in
            let safeArea = proxy.safeAreaInsets
            let screen = CGSize(
                width: proxy.size.width + safeArea.leading + safeArea.trailing,
                height: proxy.size.height + safeArea.top + safeArea.bottom
            )
            TimelineView(.animation(paused: isTimelinePaused)) { context in
                chrome(date: context.date)
                    .opacity(isChromeHidden ? 0 : 1)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        pager(size: screen, safeArea: safeArea, date: context.date)
                            .contentShape(Rectangle())
                            .gesture(interaction(width: screen.width))
                            .ignoresSafeArea()
                    }
            }
        }
        .background(Color.ypBlackUniversal.ignoresSafeArea())
        .opacity(isExiting ? 0 : 1)
        .scaleEffect(isExiting ? Constants.exitScale : 1)
        .allowsHitTesting(!viewModel.isFinished)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("onboarding")
        .sensoryFeedback(.selection, trigger: viewModel.index)
        .onChange(of: isStarted, initial: true) { _, isStarted in
            if isStarted {
                viewModel.start()
            }
        }
        .onChange(of: reduceMotion || isVoiceOverEnabled, initial: true) { _, isStatic in
            viewModel.setAutoAdvances(!isStatic)
        }
        .task(id: viewModel.timerKey) {
            await advanceWhenSegmentEnds()
        }
        .task(id: pressStartedAt) {
            await hideChromeWhileHolding()
        }
    }

    private var isTimelinePaused: Bool {
        !viewModel.hasStarted || viewModel.isPaused || !viewModel.autoAdvances
    }

    // MARK: - Pager

    private func pager(
        size: CGSize,
        safeArea: EdgeInsets,
        date: Date
    ) -> some View {
        ZStack {
            ForEach(visiblePages) { page in
                let offset = CGFloat(page.id - viewModel.index) * size.width + dragOffset
                OnboardingPageView(
                    page: page,
                    isActive: viewModel.hasStarted && page.id == viewModel.index,
                    isTextHidden: isChromeHidden,
                    zoom: zoom(for: page, at: date),
                    parallax: reduceMotion ? 0 : -offset * Constants.parallaxFactor,
                    topInset: safeArea.top + size.height * Constants.textTopRatio,
                    pageCount: viewModel.pages.count,
                    onAdjust: adjust
                )
                .frame(width: size.width, height: size.height)
                .clipped()
                .offset(x: offset)
            }
        }
    }

    private var visiblePages: [OnboardingPage] {
        viewModel.pages.filter { abs($0.id - viewModel.index) <= 1 }
    }

    private func zoom(for page: OnboardingPage, at date: Date) -> CGFloat {
        guard !reduceMotion else { return 1 }
        return 1 + Constants.maxZoom * viewModel.segmentProgress(page.id, at: date)
    }

    // MARK: - Chrome

    private func chrome(date: Date) -> some View {
        VStack(spacing: 0) {
            OnboardingProgressBar(
                count: viewModel.pages.count,
                progress: { viewModel.segmentProgress($0, at: date) }
            )
            .padding(.horizontal, Spacing.x4)
            .padding(.top, Spacing.x2)
            .accessibilityHidden(true)

            HStack {
                Spacer()
                if !viewModel.isLastPage {
                    closeButton
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Spacing.x1)
            .frame(height: Constants.closeButtonSize)

            Spacer()

            if viewModel.isLastPage {
                startButton
                    .padding(.horizontal, Spacing.x4)
                    .padding(.bottom, Spacing.x4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: viewModel.isLastPage)
    }

    private var closeButton: some View {
        Button(action: finish) {
            Image(systemName: "xmark")
                .font(.system(size: Constants.closeIconSize, weight: .semibold))
                .foregroundStyle(.ypWhiteUniversal)
                .frame(width: Constants.closeButtonSize, height: Constants.closeButtonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(NSLocalizedString("Onboarding.close", comment: "")))
        .accessibilityIdentifier("onboarding.close")
    }

    private var startButton: some View {
        Button(action: finish) {
            Text(NSLocalizedString("Onboarding.start", comment: ""))
                .ypFont(.bold17)
                .foregroundStyle(.ypWhiteUniversal)
                .frame(maxWidth: .infinity, minHeight: Constants.startButtonHeight)
                .background(.ypBlackUniversal, in: RoundedRectangle(cornerRadius: Radius.large))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("onboarding.start")
    }

    // MARK: - Gestures

    private func interaction(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if pressStartedAt == nil {
                    pressStartedAt = .now
                    viewModel.pause()
                }
                if isDragging || abs(value.translation.width) > Constants.tapSlop {
                    isDragging = true
                    dragOffset = rubberBanded(value.translation.width)
                }
            }
            .onEnded { value in
                release(value, width: width)
            }
    }

    private func release(_ value: DragGesture.Value, width: CGFloat) {
        let heldFor = Date.now.timeIntervalSince(pressStartedAt ?? .now)
        withAnimation(Constants.pageAnimation) {
            if isDragging {
                let predicted = value.predictedEndTranslation.width
                if predicted < -width * Constants.swipeThreshold {
                    viewModel.next()
                } else if predicted > width * Constants.swipeThreshold {
                    viewModel.previous()
                }
                dragOffset = 0
            } else if heldFor < Constants.holdThreshold {
                if value.location.x < width * Constants.backZoneRatio {
                    viewModel.previous()
                } else {
                    viewModel.next()
                }
            }
        }
        pressStartedAt = nil
        isDragging = false
        withAnimation(.easeOut(duration: Constants.chromeFadeDuration)) {
            isChromeHidden = false
        }
        viewModel.resume()
    }

    private func rubberBanded(_ translation: CGFloat) -> CGFloat {
        let isFirstEdge = viewModel.index == 0 && translation > 0
        let isLastEdge = viewModel.isLastPage && translation < 0
        return isFirstEdge || isLastEdge ? translation / Constants.edgeResistance : translation
    }

    // MARK: - Timers

    private func advanceWhenSegmentEnds() async {
        guard
            viewModel.hasStarted,
            viewModel.autoAdvances,
            !viewModel.isPaused,
            !viewModel.isLastPage
        else { return }
        try? await Task.sleep(for: .seconds(viewModel.remainingTime(at: .now)))
        guard !Task.isCancelled else { return }
        withAnimation(Constants.pageAnimation) {
            viewModel.timerFired()
        }
    }

    private func hideChromeWhileHolding() async {
        guard pressStartedAt != nil else { return }
        try? await Task.sleep(for: .seconds(Constants.holdThreshold))
        guard !Task.isCancelled, pressStartedAt != nil, !isDragging else { return }
        withAnimation(.easeOut(duration: Constants.chromeFadeDuration)) {
            isChromeHidden = true
        }
    }

    // MARK: - Actions

    private func adjust(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment:
            viewModel.next()
        case .decrement:
            viewModel.previous()
        @unknown default:
            break
        }
    }

    private func finish() {
        guard !viewModel.isFinished else { return }
        viewModel.finish()
        UserDefaults.standard.set(true, forKey: OnboardingStorage.completedKey)
        onExitStarted()
        withAnimation(.easeInOut(duration: Constants.exitDuration)) {
            isExiting = true
        } completion: {
            onFinished()
        }
    }
}

// MARK: - Constants

private enum Constants {
    static var pageAnimation: Animation { .snappy(duration: 0.35) }
    static let exitDuration: TimeInterval = 0.45
    static let exitScale: CGFloat = 1.08
    static let tapSlop: CGFloat = 10
    static let holdThreshold: TimeInterval = 0.25
    static let swipeThreshold: CGFloat = 0.25
    static let backZoneRatio: CGFloat = 0.3
    static let edgeResistance: CGFloat = 3
    static let parallaxFactor: CGFloat = 0.35
    static let maxZoom: CGFloat = 0.08
    static let textTopRatio: CGFloat = 0.22
    static let chromeFadeDuration: TimeInterval = 0.2
    static let closeButtonSize: CGFloat = 44
    static let closeIconSize: CGFloat = 17
    static let startButtonHeight: CGFloat = 60
}

#Preview {
    OnboardingView(
        isStarted: true,
        onExitStarted: {},
        onFinished: {}
    )
}
