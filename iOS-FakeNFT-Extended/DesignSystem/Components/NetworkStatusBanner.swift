import SwiftUI

struct NetworkStatusBanner: View {
    @Environment(NetworkMonitor.self) private var monitor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRestoredVisible = false

    var body: some View {
        VStack {
            if !monitor.isConnected {
                StatusPill(
                    symbol: "wifi.slash",
                    symbolColor: .ypRed,
                    text: NSLocalizedString("Network.offline", comment: "")
                )
                .transition(transition)
            } else if isRestoredVisible {
                StatusPill(
                    symbol: "checkmark.circle.fill",
                    symbolColor: .ypGreen,
                    text: NSLocalizedString("Network.restored", comment: "")
                )
                .transition(transition)
            }
            Spacer()
        }
        .padding(.top, Spacing.x1)
        .padding(.horizontal, Spacing.x4)
        .animation(reduceMotion ? .easeOut : Constants.appearance, value: monitor.isConnected)
        .animation(reduceMotion ? .easeOut : Constants.appearance, value: isRestoredVisible)
        .sensoryFeedback(.warning, trigger: monitor.isConnected) { _, isConnected in !isConnected }
        .sensoryFeedback(.success, trigger: monitor.reconnectCount)
        .allowsHitTesting(false)
        .onChange(of: monitor.isConnected) { _, isConnected in
            AccessibilityNotification.Announcement(NSLocalizedString(
                isConnected ? "Network.restored" : "Network.offline",
                comment: ""
            )).post()
        }
        .onChange(of: monitor.reconnectCount) {
            isRestoredVisible = true
        }
        .task(id: isRestoredVisible) {
            guard isRestoredVisible else { return }
            try? await Task.sleep(for: Constants.restoredDuration)
            guard !Task.isCancelled else { return }
            isRestoredVisible = false
        }
    }

    private var transition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .move(edge: .top)
            .combined(with: .scale(scale: Constants.insertionScale, anchor: .top))
            .combined(with: .opacity)
    }
}

// MARK: - Pill

private struct StatusPill: View {
    let symbol: String
    let symbolColor: Color
    let text: String

    var body: some View {
        HStack(spacing: Spacing.x2) {
            Image(systemName: symbol)
                .ypFont(.bold17)
                .foregroundStyle(symbolColor)
                .symbolEffect(.bounce, options: .nonRepeating, value: symbol)
            Text(text)
                .ypFont(.regular15)
                .foregroundStyle(.ypWhite)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.x4)
        .padding(.vertical, Constants.verticalPadding)
        .background(.ypBlack, in: Capsule())
        .shadow(
            color: .ypBlackUniversal.opacity(Constants.shadowOpacity),
            radius: Constants.shadowRadius,
            y: Constants.shadowOffset
        )
        .accessibilityElement(children: .combine)
    }
}

private enum Constants {
    static var appearance: Animation { .bouncy(duration: 0.45, extraBounce: 0.05) }
    static let restoredDuration: Duration = .seconds(2)
    static let insertionScale: CGFloat = 0.8
    static let verticalPadding: CGFloat = 10
    static let shadowOpacity: Double = 0.2
    static let shadowRadius: CGFloat = 12
    static let shadowOffset: CGFloat = 4
}

#if DEBUG
#Preview {
    @Previewable @State var monitor = NetworkMonitor(updates: {
        AsyncStream { continuation in
            Task {
                try? await Task.sleep(for: .seconds(1))
                continuation.yield(false)
                try? await Task.sleep(for: .seconds(3))
                continuation.yield(true)
            }
        }
    })
    Color.ypWhite
        .ignoresSafeArea()
        .overlay { NetworkStatusBanner() }
        .environment(monitor)
        .task { await monitor.run() }
}
#endif
