import Kingfisher
import SwiftUI

struct MyNftView: View {
    @State private var viewModel: MyNftViewModel

    init(userStore: UserStore, nftService: NftService) {
        _viewModel = State(initialValue: MyNftViewModel(userStore: userStore, nftService: nftService))
    }

    var body: some View {
        content
            .background(.ypWhite)
            .navigationTitle(NSLocalizedString("Profile.myNftsTitle", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .sortable(selection: $viewModel.sortOption, isEnabled: !viewModel.isEmpty)
            .prefetchImages(
                viewModel.sortedNfts.compactMap(\.images.first),
                maxPointSize: ImageLoading.TargetSize.nftRow
            )
            .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
                await viewModel.load()
            }
            .task { await viewModel.loadIfNeeded() }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            EmptyStateView(
                symbol: "square.stack.3d.up",
                title: NSLocalizedString("MyNft.empty", comment: ""),
                message: NSLocalizedString("MyNft.emptyMessage", comment: "")
            )
        } else {
            list
        }
    }

    private var list: some View {
        List {
            if viewModel.isSkeletonVisible {
                ForEach(0..<Constants.skeletonCount, id: \.self) { _ in
                    MyNftLoadingCell()
                        .myNftRowStyle()
                }
            }
            ForEach(viewModel.sortedNfts) { nft in
                MyNftCell(nft: nft)
                    .myNftRowStyle()
            }
            ForEach(viewModel.loadingSlots) { _ in
                MyNftLoadingCell()
                    .myNftRowStyle()
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDisabled(viewModel.isSkeletonVisible)
        .animation(.easeOut, value: viewModel.isSkeletonVisible)
        .contentMargins(
            .top,
            Spacing.x5,
            for: .scrollContent
        )
        .refreshable { await viewModel.load() }
    }
}

// MARK: - Cell

private struct MyNftCell: View {
    let nft: Nft

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var infoLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.x2))
            : AnyLayout(HStackLayout(spacing: Spacing.x3))
    }

    var body: some View {
        HStack(spacing: Spacing.x5) {
            Color.ypLightGrey
                .overlay {
                    KFImage(nft.images.first)
                        .downsampled(to: ImageLoading.TargetSize.nftRow)
                        .placeholder { SkeletonBlock(cornerRadius: 0) }
                        .cancelOnDisappear(true)
                        .resizable()
                        .scaledToFill()
                }
                .frame(width: Constants.imageSize, height: Constants.imageSize)
                .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
                .overlay(alignment: .topTrailing) {
                    LikeButton(nftId: nft.id)
                }

            infoLayout {
                VStack(alignment: .leading, spacing: Spacing.x1) {
                    Text(nft.name)
                        .ypFont(.bold17)
                        .foregroundStyle(.ypBlack)
                        .lineLimit(1)
                    RatingView(rating: nft.rating)
                    Text(String(format: NSLocalizedString("MyNft.author", comment: ""), nft.authorName))
                        .ypFont(.regular13)
                        .foregroundStyle(.ypBlack)
                        .lineLimit(1)
                        .padding(.top, Spacing.x0_5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: Spacing.x0_5) {
                    Text(NSLocalizedString("Cart.price", comment: ""))
                        .ypFont(.regular13)
                        .foregroundStyle(.ypBlack)
                    Text(nft.price.ethFormatted())
                        .ypFont(.bold17)
                        .foregroundStyle(.ypBlack)
                        .lineLimit(1)
                        .fixedSize()
                }
                .frame(minWidth: Constants.priceMinWidth, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(minHeight: Constants.imageSize)
    }
}

private struct MyNftLoadingCell: View {
    var body: some View {
        HStack(spacing: Spacing.x5) {
            SkeletonBlock()
                .frame(width: Constants.imageSize, height: Constants.imageSize)
            VStack(alignment: .leading, spacing: Spacing.x2) {
                SkeletonLine(width: Constants.skeletonNameWidth)
                SkeletonLine(width: Constants.skeletonRatingWidth, height: SkeletonMetrics.smallLineHeight)
                SkeletonLine(width: Constants.skeletonAuthorWidth, height: SkeletonMetrics.smallLineHeight)
            }
            Spacer(minLength: Spacing.x3)
            VStack(alignment: .leading, spacing: Spacing.x2) {
                SkeletonLine(width: Constants.skeletonLabelWidth, height: SkeletonMetrics.smallLineHeight)
                SkeletonLine(width: Constants.skeletonPriceWidth)
            }
        }
        .frame(height: Constants.imageSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(NSLocalizedString("Nft.loading", comment: "")))
    }
}

// MARK: - Style

private extension View {
    func myNftRowStyle() -> some View {
        listRowInsets(EdgeInsets(
            top: Spacing.x4,
            leading: Spacing.x4,
            bottom: Spacing.x4,
            trailing: Spacing.x10
        ))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.ypWhite)
    }
}

private enum Constants {
    static let imageSize: CGFloat = 108
    static let priceMinWidth: CGFloat = 75
    static let skeletonCount = 4
    static let skeletonNameWidth: CGFloat = 80
    static let skeletonRatingWidth: CGFloat = 68
    static let skeletonAuthorWidth: CGFloat = 70
    static let skeletonLabelWidth: CGFloat = 36
    static let skeletonPriceWidth: CGFloat = 70
}

#if DEBUG
#Preview("Данные") {
    let store = UserStore.preview()
    NavigationStack {
        MyNftView(userStore: store, nftService: NftServiceMock(delay: .seconds(1)))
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
        MyNftView(userStore: store, nftService: NftServiceMock())
    }
    .environment(store)
    .task { await store.load() }
}
#endif
