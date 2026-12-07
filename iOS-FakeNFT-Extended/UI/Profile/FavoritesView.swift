import Kingfisher
import SwiftUI

struct FavoritesView: View {
    @State private var viewModel: FavoritesViewModel
    @Environment(UserStore.self) private var userStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(userStore: UserStore, nftService: NftService) {
        _viewModel = State(initialValue: FavoritesViewModel(userStore: userStore, nftService: nftService))
    }

    var body: some View {
        content
            .background(.ypWhite)
            .navigationTitle(NSLocalizedString("Profile.favoritesTitle", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .undoToast(item: $viewModel.undoItem) {
                await viewModel.undoRemoval()
            }
            .prefetchImages(
                viewModel.nfts.compactMap(\.images.first),
                maxPointSize: ImageLoading.TargetSize.favorite
            )
            .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
                await viewModel.load()
            }
            .task { await viewModel.load() }
            .task(id: userStore.likedIds) { await viewModel.syncWithLikes() }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            EmptyStateView(
                symbol: "heart",
                title: NSLocalizedString("Favorites.empty", comment: ""),
                message: NSLocalizedString("Favorites.emptyMessage", comment: "")
            )
            .transition(.opacity)
        } else {
            grid
        }
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(
                columns: Constants.columns(for: dynamicTypeSize),
                alignment: .leading,
                spacing: Constants.rowSpacing
            ) {
                if viewModel.isSkeletonVisible {
                    ForEach(0..<Constants.skeletonCount, id: \.self) { _ in
                        FavoriteLoadingCell()
                    }
                }
                ForEach(viewModel.nfts) { nft in
                    FavoriteCell(nft: nft) {
                        viewModel.didRemove(nft)
                    }
                        .transition(.scale(scale: Constants.removalScale).combined(with: .opacity))
                }
                ForEach(viewModel.loadingSlots) { _ in
                    FavoriteLoadingCell()
                }
            }
            .padding(.horizontal, Spacing.x4)
            .padding(.top, Spacing.x5)
            .animation(.snappy, value: viewModel.nfts.map(\.id))
        }
        .scrollIndicators(.hidden)
        .scrollDisabled(viewModel.isSkeletonVisible)
        .refreshable { await viewModel.load() }
    }
}

// MARK: - Cell

private struct FavoriteCell: View {
    let nft: Nft
    let onUnlike: () -> Void

    var body: some View {
        HStack(spacing: Spacing.x3) {
            Color.ypLightGrey
                .overlay {
                    KFImage(nft.images.first)
                        .downsampled(to: ImageLoading.TargetSize.favorite)
                        .placeholder { SkeletonBlock(cornerRadius: 0) }
                        .cancelOnDisappear(true)
                        .resizable()
                        .scaledToFill()
                }
                .frame(width: Constants.imageSize, height: Constants.imageSize)
                .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
                .overlay(alignment: .topTrailing) {
                    LikeButton(
                        nftId: nft.id,
                        size: Constants.heartSize,
                        onUnlike: onUnlike
                    )
                }

            VStack(alignment: .leading, spacing: Spacing.x1) {
                Text(nft.name)
                    .ypFont(.bold17)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                RatingView(rating: nft.rating)
                Text(nft.price.ethFormatted())
                    .ypFont(.regular15)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                    .padding(.top, Spacing.x0_5)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(minHeight: Constants.imageSize)
    }
}

private struct FavoriteLoadingCell: View {
    var body: some View {
        HStack(spacing: Spacing.x3) {
            SkeletonBlock()
                .frame(width: Constants.imageSize, height: Constants.imageSize)
            VStack(alignment: .leading, spacing: Spacing.x2) {
                SkeletonLine(width: Constants.skeletonNameWidth)
                SkeletonLine(width: Constants.skeletonRatingWidth, height: SkeletonMetrics.smallLineHeight)
                SkeletonLine(width: Constants.skeletonPriceWidth, height: SkeletonMetrics.smallLineHeight)
            }
        }
        .frame(height: Constants.imageSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(NSLocalizedString("Nft.loading", comment: "")))
    }
}

private enum Constants {
    static func columns(for dynamicTypeSize: DynamicTypeSize) -> [GridItem] {
        Array(
            repeating: GridItem(
                .flexible(),
                spacing: columnSpacing,
                alignment: .leading
            ),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 2
        )
    }
    static let columnSpacing: CGFloat = 7
    static let rowSpacing: CGFloat = Spacing.x5
    static let imageSize: CGFloat = 80
    static let heartSize: CGFloat = 30
    static let removalScale: CGFloat = 0.8
    static let skeletonCount = 6
    static let skeletonNameWidth: CGFloat = 60
    static let skeletonRatingWidth: CGFloat = 50
    static let skeletonPriceWidth: CGFloat = 54
}

#if DEBUG
#Preview("Данные") {
    let store = UserStore.preview()
    NavigationStack {
        FavoritesView(userStore: store, nftService: NftServiceMock(delay: .seconds(1)))
    }
    .environment(store)
    .task { await store.load() }
}

#Preview("Пусто") {
    let store = UserStore.preview(profile: Profile(
        id: "1",
        name: "",
        avatar: "",
        description: "",
        website: "",
        nfts: [],
        likes: []
    ))
    NavigationStack {
        FavoritesView(userStore: store, nftService: NftServiceMock())
    }
    .environment(store)
    .task { await store.load() }
}
#endif
