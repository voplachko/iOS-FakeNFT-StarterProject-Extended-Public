import SwiftUI

struct UserCollectionView: View {
    @State private var viewModel: UserCollectionViewModel
    @State private var selectedNft: Nft?

    init(nftIds: [String], nftService: NftService) {
        _viewModel = State(initialValue: UserCollectionViewModel(nftIds: nftIds, nftService: nftService))
    }

    var body: some View {
        content
            .background(.ypWhite)
            .navigationTitle(NSLocalizedString("UserCollection.title", comment: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .toolbar(.hidden, for: .tabBar)
            .sheet(item: $selectedNft) { nft in
                NftDetailBridgeView(nftId: nft.id)
                    .ignoresSafeArea()
            }
            .alert(
                Text(NSLocalizedString("Error.loadData", comment: "")),
                isPresented: $viewModel.isErrorPresented
            ) {
                Button(NSLocalizedString("Error.cancel", comment: ""), role: .cancel) {}
                Button(NSLocalizedString("Error.repeat", comment: "")) {
                    Task { await viewModel.load() }
                }
            }
            .task { await viewModel.loadIfNeeded() }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            Text(NSLocalizedString("UserCollection.empty", comment: ""))
                .font(.ypBold17)
                .foregroundStyle(.ypBlack)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                grid
                    .padding(.horizontal, Spacing.x4)
                    .padding(.vertical, Spacing.x5)
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.load() }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: NftGrid.columns, spacing: NftGrid.rowSpacing) {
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
}

private enum Constants {
    static let slotAnimationDuration: TimeInterval = 0.2
}

#if DEBUG
#Preview {
    let store = UserStore.preview()
    NavigationStack {
        UserCollectionView(
            nftIds: Nft.previews.map(\.id),
            nftService: NftServiceMock(delay: .seconds(1))
        )
    }
    .environment(store)
    .task { await store.load() }
}
#endif
