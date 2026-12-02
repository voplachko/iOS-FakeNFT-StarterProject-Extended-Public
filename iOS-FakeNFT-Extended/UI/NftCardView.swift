import Kingfisher
import SwiftUI

struct NftCardView: View {
    let nft: Nft

    @Environment(UserStore.self) private var userStore

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x2) {
            image
            VStack(alignment: .leading, spacing: Spacing.x1) {
                RatingView(rating: nft.rating)
                info
            }
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Части

    private var image: some View {
        Color.ypLightGrey
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                KFImage(nft.images.first)
                    .placeholder { SkeletonBlock(cornerRadius: 0) }
                    .cancelOnDisappear(true)
                    .resizable()
                    .scaledToFill()
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
            .overlay(alignment: .topTrailing) {
                likeButton
            }
            .accessibilityHidden(true)
    }

    private var likeButton: some View {
        let isLiked = userStore.isLiked(nft.id)
        return Button {
            userStore.toggleLike(nft.id)
        } label: {
            Image(.ic40Heart)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(isLiked ? Color.ypRed : Color.ypWhiteUniversal)
                .frame(width: Constants.buttonSize, height: Constants.buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!userStore.canToggleLike(nft.id))
        .sensoryFeedback(.selection, trigger: isLiked)
        .accessibilityLabel(Text(NSLocalizedString(isLiked ? "Nft.unlike" : "Nft.like", comment: "")))
    }

    private var info: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.x1) {
                Text(nft.name)
                    .font(.ypBold17)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(nft.price.ethFormatted())
                    .font(.ypMedium10)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            cartButton
        }
    }

    private var cartButton: some View {
        let isInCart = userStore.isInCart(nft.id)
        return Button {
            userStore.toggleCart(nft.id)
        } label: {
            CartIcon(isInCart: isInCart)
                .frame(width: Constants.buttonSize, height: Constants.buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!userStore.canToggleCart(nft.id))
        .sensoryFeedback(.impact(weight: .light), trigger: isInCart)
        .accessibilityLabel(Text(NSLocalizedString(isInCart ? "Nft.removeFromCart" : "Nft.addToCart", comment: "")))
    }
}

private struct CartIcon: View {
    let isInCart: Bool

    var body: some View {
        Image(isInCart ? .ic40CartRemove : .ic40Cart)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: Constants.buttonSize, height: Constants.buttonSize)
            .foregroundStyle(.ypBlack)
    }
}

private enum Constants {
    static let buttonSize: CGFloat = 40
    static let skeletonRatingWidth: CGFloat = 68
    static let skeletonNameWidth: CGFloat = 60
    static let skeletonPriceWidth: CGFloat = 44
}

struct NftCardPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x2) {
            NftLoadingPlaceholder()
                .aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: Spacing.x1) {
                RatingView(rating: 0)
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: Spacing.x1) {
                        Text(verbatim: " ")
                            .font(.ypBold17)
                        Text(verbatim: " ")
                            .font(.ypMedium10)
                    }
                    Spacer(minLength: 0)
                    Color.clear
                        .frame(width: Constants.buttonSize, height: Constants.buttonSize)
                }
            }
            .hidden()
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: Spacing.x2) {
                    SkeletonLine(width: Constants.skeletonRatingWidth, height: SkeletonMetrics.smallLineHeight)
                    SkeletonLine(width: Constants.skeletonNameWidth)
                    SkeletonLine(width: Constants.skeletonPriceWidth, height: SkeletonMetrics.smallLineHeight)
                }
            }
        }
    }
}

enum NftGrid {
    static let columnSpacing: CGFloat = 9
    static let rowSpacing: CGFloat = Spacing.x7
    static let columns = Array(
        repeating: GridItem(
            .flexible(),
            spacing: columnSpacing,
            alignment: .top
        ),
        count: 3
    )
}

#if DEBUG
#Preview {
    let store = UserStore.preview(
        profile: Profile(
            id: "1",
            name: "",
            avatar: "",
            description: "",
            website: "",
            nfts: [],
            likes: ["1"]
        ),
        order: Order(id: "1", nfts: ["2"])
    )
    ScrollView {
        LazyVGrid(columns: NftGrid.columns, spacing: NftGrid.rowSpacing) {
            ForEach(Nft.previews) { nft in
                NftCardView(nft: nft)
            }
        }
        .padding(.horizontal, Spacing.x4)
    }
    .background(.ypWhite)
    .environment(store)
    .task { await store.load() }
}
#endif
