import Kingfisher
import SwiftUI

struct UndoToastItem: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let imageURL: URL?
    let badgeSymbol: String

    var accessibilityText: String {
        "\(subtitle): \(title)"
    }
}

extension View {
    func undoToast(
        item: Binding<UndoToastItem?>,
        undo: @escaping () async -> Void
    ) -> some View {
        modifier(UndoToastModifier(item: item, undo: undo))
    }
}

// MARK: - Modifier

private struct UndoToastModifier: ViewModifier {
    @Binding var item: UndoToastItem?
    let undo: () async -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var deadline = Date.distantFuture
    @State private var pausedRemaining: TimeInterval?
    @State private var dragOffset: CGSize = .zero
    @State private var undoCount = 0
    @State private var isConfirming = false

    private var total: TimeInterval {
        isVoiceOverEnabled ? Constants.voiceOverDuration : Constants.duration
    }

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let item {
                    toast(for: item)
                }
            }
            .animation(reduceMotion ? .easeOut : Constants.appearance, value: item)
            .sensoryFeedback(.impact(weight: .light), trigger: item?.id) { _, newId in newId != nil }
            .sensoryFeedback(.success, trigger: undoCount)
            .onChange(of: item?.id, initial: true) { _, newId in
                guard newId != nil, let item else { return }
                deadline = .now + total
                pausedRemaining = nil
                dragOffset = .zero
                isConfirming = false
                AccessibilityNotification.Announcement(item.accessibilityText).post()
            }
            .task(id: timerKey) {
                await dismissWhenExpired()
            }
    }

    private var timerKey: TimerKey {
        TimerKey(
            itemId: item?.id,
            deadline: deadline,
            isPaused: pausedRemaining != nil
        )
    }

    private func toast(for item: UndoToastItem) -> some View {
        UndoToast(
            item: item,
            countdown: Countdown(
                deadline: deadline,
                pausedRemaining: pausedRemaining,
                total: total
            ),
            isConfirmed: isConfirming,
            onUndo: performUndo
        )
        .offset(dragOffset)
        .simultaneousGesture(dragGesture)
        .padding(.horizontal, Spacing.x4)
        .padding(.bottom, Spacing.x2)
        .id(item.id)
        .transition(transition)
    }

    private var transition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: .bottom)
                .combined(with: .scale(scale: Constants.insertionScale, anchor: .bottom))
                .combined(with: .opacity),
            removal: .scale(scale: Constants.removalScale, anchor: .bottom)
                .combined(with: .opacity)
        )
    }

    // MARK: - Gestures

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard !isConfirming else { return }
                pause()
                dragOffset = rubberBanded(value.translation)
            }
            .onEnded { value in
                guard !isConfirming else { return }
                if let exit = exitOffset(for: value) {
                    dismissBySwipe(to: exit)
                } else {
                    withAnimation(Constants.snapBack) {
                        dragOffset = .zero
                    }
                    resume()
                }
            }
    }

    private func rubberBanded(_ translation: CGSize) -> CGSize {
        CGSize(
            width: translation.width,
            height: translation.height < 0 ? translation.height / Constants.rubberBand : translation.height
        )
    }

    private func exitOffset(for value: DragGesture.Value) -> CGSize? {
        let predicted = value.predictedEndTranslation
        if predicted.height > Constants.verticalDismissDistance {
            return CGSize(width: 0, height: Constants.exitDistance)
        }
        if abs(predicted.width) > Constants.horizontalDismissDistance {
            let direction: CGFloat = predicted.width > 0 ? 1 : -1
            return CGSize(width: direction * Constants.exitDistance, height: 0)
        }
        return nil
    }

    // MARK: - Timer

    private func pause() {
        guard pausedRemaining == nil else { return }
        pausedRemaining = max(0, deadline.timeIntervalSinceNow)
    }

    private func resume() {
        guard let remaining = pausedRemaining else { return }
        deadline = .now + remaining
        pausedRemaining = nil
    }

    private func dismissWhenExpired() async {
        guard let shownId = item?.id, pausedRemaining == nil, !isConfirming else { return }
        let delay = deadline.timeIntervalSinceNow
        if delay > 0 {
            try? await Task.sleep(for: .seconds(delay))
        }
        guard !Task.isCancelled, item?.id == shownId, pausedRemaining == nil else { return }
        item = nil
    }

    // MARK: - Actions

    private func performUndo() {
        guard !isConfirming, let shownId = item?.id else { return }
        pause()
        withAnimation(Constants.morph) {
            isConfirming = true
        }
        undoCount += 1
        AccessibilityNotification.Announcement(NSLocalizedString("Undo.done", comment: "")).post()
        Task { await undo() }
        Task {
            try? await Task.sleep(for: .seconds(Constants.confirmationDuration))
            guard item?.id == shownId else { return }
            item = nil
        }
    }

    private func dismissBySwipe(to exit: CGSize) {
        let shownId = item?.id
        withAnimation(.easeOut(duration: Constants.swipeOutDuration)) {
            dragOffset = exit
        }
        Task {
            try? await Task.sleep(for: .seconds(Constants.swipeOutDuration))
            guard item?.id == shownId else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                item = nil
                dragOffset = .zero
            }
        }
    }
}

private struct TimerKey: Hashable {
    let itemId: UUID?
    let deadline: Date
    let isPaused: Bool
}

private struct Countdown {
    let deadline: Date
    let pausedRemaining: TimeInterval?
    let total: TimeInterval

    var isPaused: Bool {
        pausedRemaining != nil
    }

    func remaining(at date: Date) -> TimeInterval {
        max(0, pausedRemaining ?? deadline.timeIntervalSince(date))
    }
}

// MARK: - Toast

private struct UndoToast: View {
    let item: UndoToastItem
    let countdown: Countdown
    let isConfirmed: Bool
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: Spacing.x3) {
            ToastThumbnail(url: item.imageURL, badgeSymbol: item.badgeSymbol)

            VStack(alignment: .leading, spacing: Spacing.x0_5) {
                Text(item.title)
                    .ypFont(.bold17)
                    .foregroundStyle(.ypWhite)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.subtitle)
                    .ypFont(.regular13)
                    .foregroundStyle(.ypGrey)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onUndo) {
                UndoPill(countdown: countdown, isConfirmed: isConfirmed)
            }
            .buttonStyle(.plain)
            .disabled(isConfirmed)
            .fixedSize()
        }
        .padding(Spacing.x3)
        .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
        .shadow(
            color: .ypBlackUniversal.opacity(Constants.shadowOpacity),
            radius: Constants.shadowRadius,
            y: Constants.shadowOffset
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(item.accessibilityText))
        .accessibilityAction(named: Text(NSLocalizedString("Undo.action", comment: "")), onUndo)
    }
}

private struct ToastThumbnail: View {
    let url: URL?
    let badgeSymbol: String

    @State private var bounce = false

    var body: some View {
        Color.ypLightGrey
            .overlay {
                KFImage(url)
                    .downsampled(to: ImageLoading.TargetSize.thumbnail)
                    .resizable()
                    .scaledToFill()
            }
            .frame(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
            .clipShape(RoundedRectangle(cornerRadius: Radius.small))
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: badgeSymbol)
                    .font(.system(size: Constants.badgeIconSize, weight: .bold))
                    .foregroundStyle(.ypWhiteUniversal)
                    .symbolEffect(.bounce, options: .nonRepeating, value: bounce)
                    .frame(width: Constants.badgeSize, height: Constants.badgeSize)
                    .background(.ypRed, in: Circle())
                    .overlay {
                        Circle()
                            .strokeBorder(Color.ypBlack, lineWidth: Constants.badgeBorder)
                    }
                    .offset(x: Constants.badgeOffset, y: Constants.badgeOffset)
            }
            .onAppear { bounce.toggle() }
    }
}

private struct UndoPill: View {
    let countdown: Countdown
    let isConfirmed: Bool

    var body: some View {
        TimelineView(.animation(paused: countdown.isPaused || isConfirmed)) { context in
            let fraction = isConfirmed ? 1 : countdown.remaining(at: context.date) / countdown.total
            label
                .padding(.horizontal, Spacing.x4)
                .frame(minHeight: Constants.pillHeight)
                .background {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            fillColor.opacity(Constants.trackOpacity)
                            fillColor
                                .frame(width: proxy.size.width * fraction)
                        }
                    }
                }
                .clipShape(Capsule())
                .frame(minHeight: Constants.buttonMinHeight)
                .contentShape(Rectangle())
        }
    }

    private var fillColor: Color {
        isConfirmed ? .ypGreen : .ypBlue
    }

    @ViewBuilder
    private var label: some View {
        if isConfirmed {
            HStack(spacing: Spacing.x1) {
                Image(systemName: "checkmark")
                    .ypFont(.bold17)
                    .symbolEffect(.bounce, options: .nonRepeating, value: isConfirmed)
                Text(NSLocalizedString("Undo.done", comment: ""))
                    .ypFont(.bold17)
            }
            .foregroundStyle(.ypWhiteUniversal)
            .transition(.blurReplace)
        } else {
            Text(NSLocalizedString("Undo.action", comment: ""))
                .ypFont(.bold17)
                .foregroundStyle(.ypWhiteUniversal)
                .transition(.blurReplace)
        }
    }
}

private enum Constants {
    static let duration: TimeInterval = 4
    static let voiceOverDuration: TimeInterval = 10
    static var appearance: Animation { .bouncy(duration: 0.45, extraBounce: 0.05) }
    static var snapBack: Animation { .bouncy(duration: 0.35) }
    static let swipeOutDuration: TimeInterval = 0.2
    static let insertionScale: CGFloat = 0.9
    static let removalScale: CGFloat = 0.95
    static let rubberBand: CGFloat = 4
    static let verticalDismissDistance: CGFloat = 60
    static let horizontalDismissDistance: CGFloat = 120
    static let exitDistance: CGFloat = 500
    static var morph: Animation { .bouncy(duration: 0.4) }
    static let confirmationDuration: TimeInterval = 1
    static let thumbnailSize: CGFloat = 44
    static let badgeSize: CGFloat = 20
    static let badgeIconSize: CGFloat = 9
    static let badgeBorder: CGFloat = 2
    static let badgeOffset: CGFloat = 5
    static let pillHeight: CGFloat = 36
    static let trackOpacity: Double = 0.45
    static let buttonMinHeight: CGFloat = 44
    static let shadowOpacity: Double = 0.2
    static let shadowRadius: CGFloat = 12
    static let shadowOffset: CGFloat = 4
}

#if DEBUG
#Preview {
    @Previewable @State var item: UndoToastItem? = UndoToastItem(
        title: "Lilo",
        subtitle: "Удалено из корзины",
        imageURL: Nft.previews[0].images.first,
        badgeSymbol: "cart.badge.minus"
    )
    Color.ypWhite
        .undoToast(item: $item) {}
        .onTapGesture {
            item = UndoToastItem(
                title: "April",
                subtitle: "Удалено из избранного",
                imageURL: Nft.previews[1].images.first,
                badgeSymbol: "heart.slash.fill"
            )
        }
}
#endif
