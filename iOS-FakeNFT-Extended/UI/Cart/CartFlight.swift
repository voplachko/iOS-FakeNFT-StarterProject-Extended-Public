import Kingfisher
import SwiftUI

@MainActor
@Observable
final class CartFlightCoordinator {
    struct Flight: Identifiable, Equatable {
        let id = UUID()
        let imageURL: URL?
        let startFrame: CGRect
    }

    // MARK: - State

    private(set) var flights: [Flight] = []
    private(set) var landings = 0
    private(set) var isBubbleVisible = false

    @ObservationIgnored private var hideTask: Task<Void, Never>?
    @ObservationIgnored private let bubbleLingering: Duration

    // MARK: - Init

    init(bubbleLingering: Duration = .milliseconds(900)) {
        self.bubbleLingering = bubbleLingering
    }

    // MARK: - Actions

    func launch(imageURL: URL?, from frame: CGRect) {
        guard !frame.isEmpty else { return }
        hideTask?.cancel()
        isBubbleVisible = true
        flights.append(Flight(imageURL: imageURL, startFrame: frame))
    }

    func land(_ flight: Flight) {
        guard flights.contains(flight) else { return }
        flights.removeAll { $0.id == flight.id }
        landings += 1
        scheduleBubbleHiding()
    }

    // MARK: - Private

    private func scheduleBubbleHiding() {
        hideTask?.cancel()
        let delay = bubbleLingering
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self, flights.isEmpty else { return }
            isBubbleVisible = false
        }
    }
}

// MARK: - Layer

struct CartFlightLayer: View {
    @Environment(CartFlightCoordinator.self) private var coordinator
    @Environment(UserStore.self) private var userStore

    var body: some View {
        GeometryReader { proxy in
            let safeArea = proxy.safeAreaInsets
            let screen = CGSize(
                width: proxy.size.width + safeArea.leading + safeArea.trailing,
                height: proxy.size.height + safeArea.top + safeArea.bottom
            )
            let target = CGPoint(
                x: screen.width * Constants.cartTabPosition,
                y: screen.height - safeArea.bottom - Constants.tabBarHeight / 2
            )
            ZStack {
                if coordinator.isBubbleVisible {
                    CartBubble(
                        count: max(0, userStore.cartIds.count - coordinator.flights.count),
                        landings: coordinator.landings
                    )
                    .position(target)
                    .transition(.scale(scale: Constants.bubbleInsertionScale).combined(with: .opacity))
                }
                ForEach(coordinator.flights) { flight in
                    FlyingThumbnail(flight: flight, target: target) {
                        coordinator.land(flight)
                    }
                }
            }
            .frame(width: screen.width, height: screen.height)
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .animation(.bouncy(duration: Constants.bubbleAnimationDuration), value: coordinator.isBubbleVisible)
    }
}

// MARK: - Thumbnail

private struct FlyingThumbnail: View {
    let flight: CartFlightCoordinator.Flight
    let target: CGPoint
    let onLanded: () -> Void

    @State private var progress: CGFloat = 0

    var body: some View {
        KFImage(flight.imageURL)
            .downsampled(to: ImageLoading.TargetSize.nftGrid)
            .resizable()
            .scaledToFill()
            .frame(width: flight.startFrame.width, height: flight.startFrame.height)
            .background(Color.ypLightGrey)
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
            .shadow(
                color: .ypBlackUniversal.opacity(Constants.shadowOpacity),
                radius: Constants.shadowRadius,
                y: Constants.shadowOffset
            )
            .modifier(FlightPath(
                progress: progress,
                start: CGPoint(x: flight.startFrame.midX, y: flight.startFrame.midY),
                end: target
            ))
            .onAppear {
                withAnimation(.timingCurve(0.45, 0, 0.8, 0.6, duration: Constants.flightDuration)) {
                    progress = 1
                } completion: {
                    onLanded()
                }
            }
    }
}

private struct FlightPath: ViewModifier, Animatable {
    var progress: CGFloat
    let start: CGPoint
    let end: CGPoint

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(1 - (1 - Constants.endScale) * progress)
            .rotationEffect(.degrees(Constants.rotation * progress))
            .opacity(progress < Constants.fadeStart ? 1 : (1 - progress) / (1 - Constants.fadeStart))
            .position(point(at: progress))
    }

    private func point(at progress: CGFloat) -> CGPoint {
        let control = CGPoint(
            x: (start.x + end.x) / 2,
            y: min(start.y, end.y) - Constants.arcHeight
        )
        let inverse = 1 - progress
        return CGPoint(
            x: inverse * inverse * start.x + 2 * inverse * progress * control.x + progress * progress * end.x,
            y: inverse * inverse * start.y + 2 * inverse * progress * control.y + progress * progress * end.y
        )
    }
}

// MARK: - Bubble

private struct CartBubble: View {
    let count: Int
    let landings: Int

    var body: some View {
        Image(.ic30Basket)
            .renderingMode(.template)
            .foregroundStyle(.ypWhiteUniversal)
            .frame(width: Constants.bubbleSize, height: Constants.bubbleSize)
            .background(.ypBlackUniversal, in: Circle())
            .overlay(alignment: .topTrailing) {
                Text(String(count))
                    .ypFont(.regular13)
                    .monospacedDigit()
                    .foregroundStyle(.ypWhiteUniversal)
                    .contentTransition(.numericText())
                    .padding(.horizontal, Spacing.x2)
                    .frame(minWidth: Constants.badgeSize, minHeight: Constants.badgeSize)
                    .background(.ypRed, in: Capsule())
                    .offset(x: Constants.badgeOffset, y: -Constants.badgeOffset)
                    .animation(.snappy, value: count)
            }
            .shadow(
                color: .ypBlackUniversal.opacity(Constants.shadowOpacity),
                radius: Constants.shadowRadius,
                y: Constants.shadowOffset
            )
            .keyframeAnimator(initialValue: CGFloat(1), trigger: landings) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                SpringKeyframe(Constants.bounceScale, duration: Constants.bounceUp)
                SpringKeyframe(1, duration: Constants.bounceDown, spring: .bouncy)
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: landings)
    }
}

// MARK: - Constants

private enum Constants {
    static let cartTabPosition: CGFloat = 2.5 / 4
    static let tabBarHeight: CGFloat = 49
    static let flightDuration: TimeInterval = 0.65
    static let arcHeight: CGFloat = 120
    static let endScale: CGFloat = 0.2
    static let rotation: Double = 25
    static let fadeStart: CGFloat = 0.85
    static let bubbleSize: CGFloat = 56
    static let bubbleInsertionScale: CGFloat = 0.4
    static let bubbleAnimationDuration: TimeInterval = 0.4
    static let badgeSize: CGFloat = 24
    static let badgeOffset: CGFloat = 6
    static let bounceScale: CGFloat = 1.25
    static let bounceUp: TimeInterval = 0.15
    static let bounceDown: TimeInterval = 0.35
    static let shadowOpacity: Double = 0.25
    static let shadowRadius: CGFloat = 10
    static let shadowOffset: CGFloat = 4
}
