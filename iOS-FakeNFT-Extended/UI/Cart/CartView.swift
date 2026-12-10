import Kingfisher
import SwiftUI

struct CartView: View {
    @State private var viewModel: CartViewModel
    @Environment(UserStore.self) private var userStore
    @State private var nftToRemove: Nft?

    init(userStore: UserStore, nftService: NftService) {
        _viewModel = State(initialValue: CartViewModel(userStore: userStore, nftService: nftService))
    }

    var body: some View {
        content
            .undoToast(item: $viewModel.undoItem) {
                await viewModel.undoRemoval()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !viewModel.isEmpty, viewModel.nftCount > 0 {
                    CartSummaryBar(
                        count: viewModel.nftCount,
                        total: viewModel.totalPrice
                    )
                }
            }
            .background(.ypWhite)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .sortable(selection: $viewModel.sortOption, isEnabled: !viewModel.isEmpty)
            .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
                await viewModel.load()
            }
            .cartDeleteConfirmation(item: $nftToRemove) { nft in
                withAnimation(.easeOut(duration: Constants.removalAnimationDuration)) {
                    viewModel.remove(nft)
                }
            }
            .task { await viewModel.load() }
            .task(id: userStore.cartIds) { await viewModel.syncWithCart() }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            EmptyStateView(
                symbol: "cart",
                title: NSLocalizedString("Cart.empty", comment: ""),
                message: NSLocalizedString("Cart.emptyMessage", comment: "")
            )
        } else {
            list
        }
    }

    private var list: some View {
        List {
            if viewModel.isSkeletonVisible {
                ForEach(0..<Constants.skeletonCount, id: \.self) { _ in
                    CartLoadingCell()
                        .cartRowStyle()
                }
            }
            ForEach(viewModel.sortedNfts) { nft in
                CartCell(nft: nft) {
                    nftToRemove = nft
                }
                .cartRowStyle()
            }
            ForEach(viewModel.loadingSlots) { _ in
                CartLoadingCell()
                    .cartRowStyle()
            }
        }
        .listStyle(.plain)
        .scrollDisabled(viewModel.isSkeletonVisible)
        .animation(.easeOut, value: viewModel.isSkeletonVisible)
        .scrollContentBackground(.hidden)
        .contentMargins(
            .top,
            Spacing.x5,
            for: .scrollContent
        )
        .refreshable { await viewModel.load() }
    }
}

// MARK: - Cell

private struct CartCell: View {
    let nft: Nft
    let onDelete: () -> Void

    @Environment(UserStore.self) private var userStore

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
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.x1) {
                Text(nft.name)
                    .ypFont(.bold17)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                RatingView(rating: nft.rating)
                Text(NSLocalizedString("Cart.price", comment: ""))
                    .ypFont(.regular13)
                    .foregroundStyle(.ypBlack)
                    .padding(.top, Spacing.x3)
                Text(nft.price.ethFormatted())
                    .ypFont(.bold17)
                    .foregroundStyle(.ypBlack)
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            Button(action: onDelete) {
                Image(.ic40CartRemove)
                    .renderingMode(.template)
                    .foregroundStyle(.ypBlack)
                    .frame(width: Constants.buttonSize, height: Constants.buttonSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!userStore.canToggleCart(nft.id))
            .accessibilityLabel(Text(NSLocalizedString("Nft.removeFromCart", comment: "")))
        }
    }
}

private struct CartLoadingCell: View {
    var body: some View {
        HStack(spacing: Spacing.x5) {
            SkeletonBlock()
                .frame(width: Constants.imageSize, height: Constants.imageSize)
            VStack(alignment: .leading, spacing: Spacing.x2) {
                SkeletonLine(width: Constants.skeletonNameWidth)
                SkeletonLine(width: Constants.skeletonRatingWidth, height: SkeletonMetrics.smallLineHeight)
                SkeletonLine(width: Constants.skeletonLabelWidth, height: SkeletonMetrics.smallLineHeight)
                    .padding(.top, Spacing.x3)
                SkeletonLine(width: Constants.skeletonPriceWidth)
            }
            Spacer(minLength: 0)
        }
        .frame(height: Constants.imageSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(NSLocalizedString("Nft.loading", comment: "")))
    }
}

// MARK: - Summary

private struct CartSummaryBar: View {
    let count: Int
    let total: Double

    var body: some View {
        HStack(spacing: Spacing.x6) {
            VStack(alignment: .leading, spacing: Spacing.x0_5) {
                Text(String(format: NSLocalizedString("Cart.count", comment: ""), count))
                    .ypFont(.regular15)
                    .foregroundStyle(.ypBlack)
                Text(total.ethFormatted())
                    .ypFont(.bold17)
                    .foregroundStyle(.ypGreen)
            }
            .accessibilityElement(children: .combine)

            NavigationLink(value: AppRoute.payment) {
                Text(NSLocalizedString("Cart.toPayment", comment: ""))
                    .ypFont(.bold17)
                    .foregroundStyle(.ypWhite)
                    .frame(maxWidth: .infinity, minHeight: Constants.payButtonHeight)
                    .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("cart.toPayment")
        }
        .padding(Spacing.x4)
        .background(
            .ypLightGrey,
            in: UnevenRoundedRectangle(
                topLeadingRadius: Radius.medium,
                topTrailingRadius: Radius.medium
            )
        )
    }
}

// MARK: - Style

private extension View {
    func cartRowStyle() -> some View {
        listRowInsets(EdgeInsets(
            top: Spacing.x4,
            leading: Spacing.x4,
            bottom: Spacing.x4,
            trailing: Spacing.x4
        ))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.ypWhite)
    }
}

private enum Constants {
    static let imageSize: CGFloat = 108
    static let buttonSize: CGFloat = 40
    static let payButtonHeight: CGFloat = 44
    static let removalAnimationDuration: TimeInterval = 0.25
    static let skeletonCount = 3
    static let skeletonNameWidth: CGFloat = 90
    static let skeletonRatingWidth: CGFloat = 68
    static let skeletonLabelWidth: CGFloat = 36
    static let skeletonPriceWidth: CGFloat = 80
}

#if DEBUG
#Preview("Данные") {
    let store = UserStore.preview()
    NavigationStack {
        CartView(userStore: store, nftService: NftServiceMock(delay: .seconds(1)))
    }
    .environment(store)
    .task { await store.load() }
}

#Preview("Пусто") {
    let store = UserStore.preview(order: Order(id: "1", nfts: []))
    NavigationStack {
        CartView(userStore: store, nftService: NftServiceMock())
    }
    .environment(store)
    .task { await store.load() }
}
#endif
