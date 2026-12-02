import SwiftUI

struct NftLoadingPlaceholder: View {
    var body: some View {
        RoundedRectangle(cornerRadius: Radius.medium)
            .fill(Color.ypLightGrey)
            .overlay {
                ProgressView()
                    .tint(.ypBlack)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(NSLocalizedString("Nft.loading", comment: "")))
    }
}

#Preview {
    HStack(spacing: Spacing.x4) {
        NftLoadingPlaceholder()
            .frame(width: Constants.cartImageSize, height: Constants.cartImageSize)
        NftLoadingPlaceholder()
            .aspectRatio(1, contentMode: .fit)
    }
    .padding(Spacing.x4)
}

private enum Constants {
    static let cartImageSize: CGFloat = 108
}
