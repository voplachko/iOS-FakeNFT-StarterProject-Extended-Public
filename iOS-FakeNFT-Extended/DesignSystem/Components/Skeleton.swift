import SwiftUI

struct SkeletonBlock: View {
    var cornerRadius: CGFloat = Radius.medium

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(Color.ypLightGrey)
            .shimmering()
    }
}

struct SkeletonLine: View {
    let width: CGFloat
    var height: CGFloat = SkeletonMetrics.lineHeight

    var body: some View {
        SkeletonBlock(cornerRadius: height / 2)
            .frame(width: width, height: height)
    }
}

enum SkeletonMetrics {
    static let lineHeight: CGFloat = 14
    static let smallLineHeight: CGFloat = 10
}

// MARK: - Shimmer

private struct ShimmerModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content
                .overlay {
                    TimelineView(.animation) { context in
                        GeometryReader { proxy in
                            highlight
                                .frame(width: proxy.size.width * Constants.bandRatio)
                                .offset(x: offset(width: proxy.size.width, date: context.date))
                        }
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                }
        }
    }

    private var highlight: some View {
        LinearGradient(
            colors: [.clear, Color.ypWhiteUniversal.opacity(highlightOpacity), .clear],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var highlightOpacity: Double {
        colorScheme == .dark ? Constants.darkOpacity : Constants.lightOpacity
    }

    private func offset(width: CGFloat, date: Date) -> CGFloat {
        let progress = date.timeIntervalSinceReferenceDate
            .truncatingRemainder(dividingBy: Constants.period) / Constants.period
        let band = width * Constants.bandRatio
        return (width + band) * progress - band
    }
}

private enum Constants {
    static let period: TimeInterval = 1.4
    static let bandRatio: CGFloat = 0.6
    static let lightOpacity: Double = 0.6
    static let darkOpacity: Double = 0.12
    static let previewBlockHeight: CGFloat = 140
    static let previewLongLine: CGFloat = 180
    static let previewShortLine: CGFloat = 90
}

extension View {
    func shimmering() -> some View {
        modifier(ShimmerModifier())
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.x2) {
        SkeletonBlock()
            .frame(height: Constants.previewBlockHeight)
        SkeletonLine(width: Constants.previewLongLine)
        SkeletonLine(width: Constants.previewShortLine, height: SkeletonMetrics.smallLineHeight)
    }
    .padding(Spacing.x4)
}
