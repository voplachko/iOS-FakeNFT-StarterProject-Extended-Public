import Kingfisher
import SwiftUI

struct CollectionView: View {
    @State private var viewModel: CollectionViewModel
    @State private var selectedNft: Nft?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        collection: NftCollection,
        collectionsService: CollectionsService,
        nftService: NftService
    ) {
        _viewModel = State(initialValue: CollectionViewModel(
            collection: collection,
            collectionsService: collectionsService,
            nftService: nftService
        ))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    CollectionCover(url: viewModel.collection.coverURL)
                    info
                        .padding(.horizontal, Spacing.x4)
                        .padding(.top, Spacing.x4)
                    grid
                        .padding(.horizontal, Spacing.x4)
                        .padding(.top, Spacing.x6)
                        .padding(.bottom, Spacing.x6)
                }
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
            .refreshable { await viewModel.load() }

            backButton
        }
        .background(.ypWhite)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .toolbarRole(.editor)
        .sheet(item: $selectedNft) { nft in
            NftDetailBridgeView(nftId: nft.id)
                .ignoresSafeArea()
        }
        .prefetchImages(
            viewModel.nfts.compactMap(\.images.first),
            maxPointSize: ImageLoading.TargetSize.nftGrid(for: dynamicTypeSize)
        )
        .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
            await viewModel.load()
        }
        .task { await viewModel.loadIfNeeded() }
    }

    // MARK: - Части

    private var info: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(viewModel.collection.name)
                .ypFont(.bold22)
                .foregroundStyle(.ypBlack)
                .accessibilityAddTraits(.isHeader)

            author
                .padding(.top, Spacing.x2)

            Text(viewModel.collection.description)
                .ypFont(.regular13)
                .foregroundStyle(.ypBlack)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.x1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var author: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.x1) {
            Text(NSLocalizedString("Collection.author", comment: ""))
                .ypFont(.regular13)
                .foregroundStyle(.ypBlack)

            if let url = viewModel.collection.websiteURL {
                NavigationLink(value: AppRoute.website(url)) {
                    Text(viewModel.collection.author)
                        .ypFont(.regular15)
                        .foregroundStyle(.ypBlue)
                        .lineLimit(1)
                }
                .accessibilityHint(Text(NSLocalizedString("Collection.authorHint", comment: "")))
            } else {
                Text(viewModel.collection.author)
                    .ypFont(.regular15)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
            }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: NftGrid.columns(for: dynamicTypeSize), spacing: NftGrid.rowSpacing) {
            ForEach(viewModel.slots) { slot in
                switch slot {
                case .loading:
                    NftCardPlaceholder()
                case .loaded(let nft):
                    NftCardView(nft: nft)
                        .contentShape(Rectangle())
                        .onTapGesture { selectedNft = nft }
                        .accessibilityAction(named: Text(NSLocalizedString("Nft.open", comment: ""))) {
                            selectedNft = nft
                        }
                }
            }
        }
        .animation(.easeOut(duration: Constants.slotAnimationDuration), value: viewModel.slots)
    }

    private var backButton: some View {
        BackButton(size: Constants.backButtonSize)
            .padding(.leading, Spacing.x1)
    }
}

private struct CollectionCover: View {
    let url: URL?

    var body: some View {
        GeometryReader { geometry in
            let stretch = max(0, geometry.frame(in: .scrollView).minY)
            Color.ypLightGrey
                .overlay {
                    KFImage(url)
                        .downsampled(to: ImageLoading.TargetSize.cover)
                        .placeholder { SkeletonBlock(cornerRadius: 0) }
                        .resizable()
                        .scaledToFill()
                }
                .frame(width: geometry.size.width, height: Constants.coverHeight + stretch)
                .clipShape(UnevenRoundedRectangle(
                    bottomLeadingRadius: Radius.medium,
                    bottomTrailingRadius: Radius.medium
                ))
                .offset(y: -stretch)
        }
        .frame(height: Constants.coverHeight)
        .accessibilityHidden(true)
    }
}

private enum Constants {
    static let backButtonSize: CGFloat = 24
    static let slotAnimationDuration: TimeInterval = 0.2
    static let coverHeight: CGFloat = 310
}

#if DEBUG
#Preview {
    let store = UserStore.preview()
    NavigationStack {
        CollectionView(
            collection: NftCollection.previews[0],
            collectionsService: CollectionsServiceMock(),
            nftService: NftServiceMock(delay: .seconds(1))
        )
    }
    .environment(store)
    .task { await store.load() }
}
#endif
