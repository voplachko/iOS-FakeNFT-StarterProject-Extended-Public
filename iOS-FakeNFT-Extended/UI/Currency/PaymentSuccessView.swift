import SwiftUI

struct PaymentSuccessView: View {
    let onBackToCart: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .hidden
    @State private var isFloating = false

    private enum Phase: Int, Comparable {
        case hidden
        case background
        case image
        case landed
        case title
        case button
        case leaving

        static func < (lhs: Phase, rhs: Phase) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    var body: some View {
        VStack(spacing: Spacing.x5) {
            Spacer()
            image
            title
            Spacer()
            button
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.ypWhite
                .opacity(phase >= .background ? 1 : 0)
                .ignoresSafeArea()
        }
        .sensoryFeedback(.success, trigger: phase) { _, newPhase in
            newPhase == .landed || (reduceMotion && newPhase == .button)
        }
        .task { await playEntrance() }
    }

    // MARK: - Parts

    private var image: some View {
        Image(.paymentSuccess)
            .resizable()
            .scaledToFit()
            .frame(width: Constants.imageSize, height: Constants.imageSize)
            .background {
                if !reduceMotion {
                    SuccessRing(isFired: phase >= .landed && phase != .leaving)
                    ConfettiBurst(isFired: phase >= .landed)
                }
            }
            .scaleEffect(imageScale)
            .rotationEffect(.degrees(phase >= .image || reduceMotion ? 0 : Constants.imageStartRotation))
            .offset(y: isFloating ? -Constants.floatDistance : 0)
            .opacity(phase >= .image && phase != .leaving ? 1 : 0)
            .accessibilityHidden(true)
    }

    private var imageScale: CGFloat {
        if reduceMotion { return 1 }
        switch phase {
        case .hidden, .background: return Constants.imageStartScale
        case .leaving: return Constants.imageExitScale
        default: return 1
        }
    }

    private var title: some View {
        Text(NSLocalizedString("Payment.success", comment: ""))
            .ypFont(.bold22)
            .foregroundStyle(.ypBlack)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.x8)
            .opacity(phase >= .title && phase != .leaving ? 1 : 0)
            .blur(radius: phase >= .title || reduceMotion ? 0 : Constants.titleBlur)
            .offset(y: phase >= .title || reduceMotion ? 0 : Constants.titleRise)
            .accessibilityIdentifier("payment.success")
            .accessibilityAddTraits(.isHeader)
    }

    private var button: some View {
        Button(action: leave) {
            Text(NSLocalizedString("Payment.backToCart", comment: ""))
                .ypFont(.bold17)
                .foregroundStyle(.ypWhite)
                .frame(maxWidth: .infinity, minHeight: Constants.buttonHeight)
                .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
        }
        .buttonStyle(.plain)
        .disabled(phase != .button)
        .accessibilityIdentifier("payment.backToCart")
        .padding(.horizontal, Spacing.x4)
        .padding(.bottom, Spacing.x4)
        .opacity(phase == .button ? 1 : 0)
        .offset(y: phase == .button || reduceMotion ? 0 : Constants.buttonRise)
    }

    // MARK: - Animation

    private func playEntrance() async {
        if reduceMotion {
            withAnimation(.easeOut(duration: Constants.reducedDuration)) {
                phase = .button
            }
            return
        }
        withAnimation(.easeOut(duration: Constants.backgroundDuration)) {
            phase = .background
        }
        await step(to: .image, after: Constants.imageDelay, animation: Constants.imageAnimation)
        await step(to: .landed, after: Constants.landingDelay, animation: nil)
        await step(to: .title, after: Constants.titleDelay, animation: Constants.titleAnimation)
        await step(to: .button, after: Constants.buttonDelay, animation: Constants.buttonAnimation)
        withAnimation(.easeInOut(duration: Constants.floatDuration).repeatForever(autoreverses: true)) {
            isFloating = true
        }
    }

    private func step(
        to next: Phase,
        after delay: TimeInterval,
        animation: Animation?
    ) async {
        try? await Task.sleep(for: .seconds(delay))
        guard !Task.isCancelled, phase < .leaving else { return }
        withAnimation(animation) {
            phase = next
        }
    }

    private func leave() {
        guard phase == .button else { return }
        withAnimation(.easeInOut(duration: Constants.exitDuration)) {
            isFloating = false
            phase = .leaving
        } completion: {
            onBackToCart()
        }
    }
}

// MARK: - Ring

private struct SuccessRing: View {
    let isFired: Bool

    var body: some View {
        Circle()
            .stroke(Color.ypGreen, lineWidth: Constants.ringWidth)
            .scaleEffect(isFired ? Constants.ringEndScale : Constants.ringStartScale)
            .opacity(isFired ? 0 : Constants.ringStartOpacity)
            .animation(.easeOut(duration: Constants.ringDuration), value: isFired)
    }
}

// MARK: - Confetti

private struct ConfettiBurst: View {
    let isFired: Bool

    @State private var firedAt: Date?
    @State private var particles: [Particle] = []

    var body: some View {
        TimelineView(.animation(paused: firedAt == nil)) { context in
            Canvas { canvas, size in
                guard let firedAt else { return }
                let time = context.date.timeIntervalSince(firedAt)
                let origin = CGPoint(x: size.width / 2, y: size.height / 2)
                for particle in particles {
                    draw(particle, at: time, from: origin, in: &canvas)
                }
            }
        }
        .frame(width: Constants.confettiArea.width, height: Constants.confettiArea.height)
        .allowsHitTesting(false)
        .onChange(of: isFired) { _, isFired in
            guard isFired, firedAt == nil, particles.isEmpty else { return }
            particles = (0..<Constants.particleCount).map { _ in Particle.random() }
            firedAt = .now
        }
        .task(id: firedAt) {
            guard firedAt != nil else { return }
            try? await Task.sleep(for: .seconds(Constants.lifetimeRange.upperBound))
            guard !Task.isCancelled else { return }
            firedAt = nil
        }
    }

    private func draw(
        _ particle: Particle,
        at time: TimeInterval,
        from origin: CGPoint,
        in canvas: inout GraphicsContext
    ) {
        let life = time / particle.lifetime
        guard life < 1 else { return }
        let point = CGPoint(
            x: origin.x + particle.velocity.dx * time,
            y: origin.y + particle.velocity.dy * time + Constants.gravity * time * time / 2
        )
        var context = canvas
        context.opacity = 1 - life * life
        context.translateBy(x: point.x, y: point.y)
        context.rotate(by: .degrees(particle.spin * time))
        let rect = CGRect(
            x: -particle.size.width / 2,
            y: -particle.size.height / 2,
            width: particle.size.width,
            height: particle.size.height
        )
        let path = particle.isRound
            ? Path(ellipseIn: rect)
            : Path(roundedRect: rect, cornerRadius: Constants.particleCorner)
        context.fill(path, with: .color(particle.color))
    }
}

private struct Particle {
    let velocity: CGVector
    let size: CGSize
    let color: Color
    let spin: Double
    let lifetime: TimeInterval
    let isRound: Bool

    static func random() -> Particle {
        let angle = Double.random(in: 0..<(2 * .pi))
        let speed = Double.random(in: Constants.speedRange)
        let width = CGFloat.random(in: Constants.particleSizeRange)
        let isRound = Bool.random()
        return Particle(
            velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed - Constants.upwardBias),
            size: CGSize(width: width, height: isRound ? width : width * Constants.ribbonRatio),
            color: Constants.confettiColors.randomElement() ?? .ypBlue,
            spin: Double.random(in: -Constants.maxSpin...Constants.maxSpin),
            lifetime: Double.random(in: Constants.lifetimeRange),
            isRound: isRound
        )
    }
}

// MARK: - Constants

private enum Constants {
    static var imageAnimation: Animation { .bouncy(duration: 0.6, extraBounce: 0.15) }
    static var titleAnimation: Animation { .easeOut(duration: 0.45) }
    static var buttonAnimation: Animation { .snappy(duration: 0.4) }
    static let imageSize: CGFloat = 278
    static let buttonHeight: CGFloat = 60
    static let imageStartScale: CGFloat = 0.3
    static let imageExitScale: CGFloat = 0.85
    static let imageStartRotation: Double = -8
    static let floatDistance: CGFloat = 4
    static let floatDuration: TimeInterval = 2.4
    static let titleBlur: CGFloat = 8
    static let titleRise: CGFloat = 12
    static let buttonRise: CGFloat = 80
    static let backgroundDuration: TimeInterval = 0.2
    static let imageDelay: TimeInterval = 0.1
    static let landingDelay: TimeInterval = 0.3
    static let titleDelay: TimeInterval = 0.12
    static let buttonDelay: TimeInterval = 0.18
    static let exitDuration: TimeInterval = 0.3
    static let reducedDuration: TimeInterval = 0.3
    static let ringWidth: CGFloat = 3
    static let ringStartScale: CGFloat = 0.6
    static let ringEndScale: CGFloat = 1.6
    static let ringStartOpacity: Double = 0.6
    static let ringDuration: TimeInterval = 0.8
    static let confettiArea = CGSize(width: 700, height: 900)
    static let particleCount = 70
    static let speedRange: ClosedRange<Double> = 180...460
    static let upwardBias: Double = 160
    static let gravity: Double = 620
    static let particleSizeRange: ClosedRange<CGFloat> = 6...11
    static let ribbonRatio: CGFloat = 1.8
    static let particleCorner: CGFloat = 2
    static let maxSpin: Double = 540
    static let lifetimeRange: ClosedRange<Double> = 1.2...1.9
    static let confettiColors: [Color] = [.ypBlue, .ypGreen, .ypRed, .ypYellow]
}

#Preview {
    PaymentSuccessView {}
}
