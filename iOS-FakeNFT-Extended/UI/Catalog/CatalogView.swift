import Kingfisher
import SwiftUI

struct CatalogView: View {
    @State private var viewModel: CatalogViewModel

    init(service: CollectionsService) {
        _viewModel = State(initialValue: CatalogViewModel(service: service))
    }

    var body: some View {
        List {
            if isSkeletonVisible {
                ForEach(0..<Constants.skeletonCount, id: \.self) { _ in
                    CatalogSkeletonCell()
                        .catalogRowStyle()
                }
            } else {
                ForEach(viewModel.sortedCollections) { collection in
                    CatalogCell(collection: collection)
                        .background {
                            NavigationLink(value: AppRoute.collection(collection)) { EmptyView() }
                                .opacity(0)
                        }
                        .catalogRowStyle()
                }
            }
        }
        .listStyle(.plain)
        .scrollDisabled(isSkeletonVisible)
        .animation(.easeOut, value: isSkeletonVisible)
        .scrollContentBackground(.hidden)
        .contentMargins(
            .top,
            Spacing.x5,
            for: .scrollContent
        )
        .background(.ypWhite)
        .refreshable { await viewModel.load() }
        .sortable(selection: $viewModel.sortOption)
        .navigationBarTitleDisplayMode(.inline)
        .prefetchImages(
            viewModel.sortedCollections.compactMap(\.coverURL),
            maxPointSize: ImageLoading.TargetSize.cover
        )
        .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
            await viewModel.load()
        }
        .task { await viewModel.loadIfNeeded() }
    }

    private var isSkeletonVisible: Bool {
        viewModel.isLoading && viewModel.collections.isEmpty
    }
}

private struct CatalogCell: View {
    let collection: NftCollection

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x1) {
            Color.ypLightGrey
                .frame(height: Constants.coverHeight)
                .overlay {
                    KFImage(collection.coverURL)
                        .downsampled(to: ImageLoading.TargetSize.cover)
                        .placeholder { SkeletonBlock(cornerRadius: 0) }
                        .cancelOnDisappear(true)
                        .resizable()
                        .scaledToFill()
                }
                .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
                .zoomTransitionSource(id: collection.id)

            Text(title)
                .ypFont(.bold17)
                .foregroundStyle(.ypBlack)
                .lineLimit(2)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("catalog.collection.\(collection.id)")
    }

    private var title: String {
        String(
            format: NSLocalizedString("Catalog.collectionTitle", comment: ""),
            collection.name,
            collection.nfts.count
        )
    }
}

private struct CatalogSkeletonCell: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x1) {
            SkeletonBlock()
                .frame(height: Constants.coverHeight)
            SkeletonLine(width: Constants.skeletonTitleWidth)
                .frame(height: Constants.titleHeight)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(NSLocalizedString("Common.loading", comment: "")))
    }
}

// MARK: - Style

private extension View {
    func catalogRowStyle() -> some View {
        listRowInsets(EdgeInsets(
            top: 0,
            leading: Spacing.x4,
            bottom: Constants.rowSpacing,
            trailing: Spacing.x4
        ))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.ypWhite)
    }
}

private enum Constants {
    static let coverHeight: CGFloat = 140
    static let rowSpacing: CGFloat = 21
    static let titleHeight: CGFloat = 22
    static let skeletonTitleWidth: CGFloat = 180
    static let skeletonCount = 4
}

#if DEBUG
#Preview("Данные") {
    NavigationStack {
        CatalogView(service: CollectionsServiceMock(delay: .seconds(1)))
    }
    .environment(ServicesAssembly(networkClient: DefaultNetworkClient(), nftStorage: NftStorageImpl()))
    .environment(UserStore.preview())
}

#Preview("Ошибка") {
    NavigationStack {
        CatalogView(service: CollectionsServiceMock(error: NetworkClientError.httpStatusCode(500)))
    }
    .environment(ServicesAssembly(networkClient: DefaultNetworkClient(), nftStorage: NftStorageImpl()))
    .environment(UserStore.preview())
}
#endif
