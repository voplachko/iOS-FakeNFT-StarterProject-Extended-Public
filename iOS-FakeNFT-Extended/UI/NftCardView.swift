import Kingfisher
import SwiftUI

struct NftCardView: View {
    let nft: Nft

    @Environment(UserStore.self) private var userStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(CartFlightCoordinator.self) private var cartFlight: CartFlightCoordinator?
    @State private var imageFrame: CGRect = .zero

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x2) {
            image
            VStack(alignment: .leading, spacing: Spacing.x1) {
                RatingView(rating: nft.rating)
                info
            }
        }
        .accessibilityElement(children: .contain)
        .contextMenu {
            menuItems
        } preview: {
            NftContextPreview(nft: nft)
        }
    }

    // MARK: - Части

    private var image: some View {
        Color.ypLightGrey
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                KFImage(nft.images.first)
                    .downsampled(to: ImageLoading.TargetSize.nftGrid(for: dynamicTypeSize))
                    .placeholder { SkeletonBlock(cornerRadius: 0) }
                    .cancelOnDisappear(true)
                    .resizable()
                    .scaledToFill()
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                imageFrame = frame
            }
            .overlay(alignment: .topTrailing) {
                LikeButton(nftId: nft.id)
            }
            .accessibilityHidden(true)
    }

    private var info: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.x1) {
                Text(nft.name)
                    .ypFont(.bold17)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(nft.price.ethFormatted())
                    .ypFont(.medium10)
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
            toggleCart()
        } label: {
            CartIcon(isInCart: isInCart)
                .frame(width: Constants.buttonSize, height: Constants.buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!userStore.canToggleCart(nft.id))
        .sensoryFeedback(.impact(weight: .light), trigger: isInCart)
        .accessibilityLabel(Text(NSLocalizedString(isInCart ? "Nft.removeFromCart" : "Nft.addToCart", comment: "")))
        .accessibilityIdentifier("nft.cart.\(nft.id)")
    }
}

extension NftCardView {
    @ViewBuilder
    private var menuItems: some View {
        let isInCart = userStore.isInCart(nft.id)
        let isLiked = userStore.isLiked(nft.id)

        Button {
            toggleCart()
        } label: {
            Label(
                NSLocalizedString(isInCart ? "Nft.removeFromCart" : "Nft.addToCart", comment: ""),
                systemImage: isInCart ? "cart.badge.minus" : "cart.badge.plus"
            )
        }
        .disabled(!userStore.canToggleCart(nft.id))

        Button {
            userStore.toggleLike(nft.id)
        } label: {
            Label(
                NSLocalizedString(isLiked ? "Nft.unlike" : "Nft.like", comment: ""),
                systemImage: isLiked ? "heart.slash" : "heart"
            )
        }
        .disabled(!userStore.canToggleLike(nft.id))

        if let url = nft.images.first {
            ShareLink(
                item: url,
                subject: Text(nft.name),
                message: Text(String(
                    format: NSLocalizedString("Nft.shareMessage", comment: ""),
                    nft.name,
                    nft.price.ethFormatted()
                ))
            ) {
                Label(NSLocalizedString("Nft.share", comment: ""), systemImage: "square.and.arrow.up")
            }
        }
    }

    private func toggleCart() {
        let wasInCart = userStore.isInCart(nft.id)
        userStore.toggleCart(nft.id)
        guard !wasInCart, userStore.isInCart(nft.id), !reduceMotion else { return }
        cartFlight?.launch(imageURL: nft.images.first, from: imageFrame)
    }
}

private struct NftContextPreview: View {
    let nft: Nft

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x3) {
            Color.ypLightGrey
                .overlay {
                    KFImage(nft.images.first)
                        .downsampled(to: ImageLoading.TargetSize.preview)
                        .resizable()
                        .scaledToFill()
                }
                .frame(width: Constants.previewSize, height: Constants.previewSize)
                .clipShape(RoundedRectangle(cornerRadius: Radius.medium))

            VStack(alignment: .leading, spacing: Spacing.x1) {
                Text(nft.name)
                    .ypFont(.bold17)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(2)
                RatingView(rating: nft.rating)
                Text(nft.price.ethFormatted())
                    .ypFont(.regular15)
                    .foregroundStyle(.ypBlack)
            }
        }
        .padding(Spacing.x4)
        .frame(width: Constants.previewSize + Spacing.x8)
        .background(.ypWhite)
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
    static let previewSize: CGFloat = 280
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
                            .ypFont(.bold17)
                        Text(verbatim: " ")
                            .ypFont(.medium10)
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
    static let columns = columns(for: .large)

    static func columns(for dynamicTypeSize: DynamicTypeSize) -> [GridItem] {
        Array(
            repeating: GridItem(
                .flexible(),
                spacing: columnSpacing,
                alignment: .top
            ),
            count: dynamicTypeSize.isAccessibilitySize ? 2 : 3
        )
    }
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
