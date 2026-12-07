import SwiftUI

struct PaymentSuccessView: View {
    let onBackToCart: () -> Void

    @State private var isShown = false

    var body: some View {
        VStack(spacing: Spacing.x5) {
            Spacer()
            Image(.paymentSuccess)
                .resizable()
                .scaledToFit()
                .frame(width: Constants.imageSize, height: Constants.imageSize)
                .accessibilityHidden(true)
            Text(NSLocalizedString("Payment.success", comment: ""))
                .ypFont(.bold22)
                .foregroundStyle(.ypBlack)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.x8)
                .accessibilityIdentifier("payment.success")
            Spacer()
            Button(action: onBackToCart) {
                Text(NSLocalizedString("Payment.backToCart", comment: ""))
                    .ypFont(.bold17)
                    .foregroundStyle(.ypWhite)
                    .frame(maxWidth: .infinity, minHeight: Constants.buttonHeight)
                    .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("payment.backToCart")
            .padding(.horizontal, Spacing.x4)
            .padding(.bottom, Spacing.x4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ypWhite)
        .sensoryFeedback(.success, trigger: isShown)
        .onAppear { isShown = true }
    }
}

private enum Constants {
    static let imageSize: CGFloat = 278
    static let buttonHeight: CGFloat = 60
}

#Preview {
    PaymentSuccessView {}
}
