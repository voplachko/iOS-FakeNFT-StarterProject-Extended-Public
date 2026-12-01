import Kingfisher
import SwiftUI

struct StatisticsView: View {
    @State private var viewModel: StatisticsViewModel
    private let usersService: UsersService
    private let nftService: NftService

    init(usersService: UsersService, nftService: NftService) {
        _viewModel = State(initialValue: StatisticsViewModel(usersService: usersService))
        self.usersService = usersService
        self.nftService = nftService
    }

    var body: some View {
        List {
            ForEach(viewModel.users) { user in
                StatisticsRow(place: viewModel.place(of: user), user: user)
                    .background {
                        NavigationLink(value: user) { EmptyView() }
                            .opacity(0)
                    }
                    .statisticsRowStyle()
                    .onAppear {
                        Task { await viewModel.loadMoreIfNeeded(after: user) }
                    }
            }
            if viewModel.isLoadingNextPage {
                ProgressView()
                    .tint(.ypBlack)
                    .frame(maxWidth: .infinity)
                    .statisticsRowStyle()
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, Spacing.x5, for: .scrollContent)
        .background(.ypWhite)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .sortable(selection: $viewModel.sortOption)
        .loadingOverlay(viewModel.isLoading && viewModel.users.isEmpty)
        .refreshable { await viewModel.reload() }
        .navigationDestination(for: User.self) { user in
            UserCardView(user: user, usersService: usersService, nftService: nftService)
        }
        .alert(
            Text(NSLocalizedString("Error.loadData", comment: "")),
            isPresented: $viewModel.isErrorPresented
        ) {
            Button(NSLocalizedString("Error.cancel", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("Error.repeat", comment: "")) {
                Task {
                    if viewModel.users.isEmpty {
                        await viewModel.reload()
                    } else {
                        await viewModel.loadNextPage()
                    }
                }
            }
        }
        .task(id: viewModel.sortOption) { await viewModel.loadFirstPageIfNeeded() }
    }
}

// MARK: - Row

private struct StatisticsRow: View {
    let place: Int
    let user: User

    var body: some View {
        HStack(spacing: Spacing.x2) {
            Text(String(place))
                .font(.ypRegular15)
                .foregroundStyle(.ypBlack)
                .frame(minWidth: Constants.placeWidth, alignment: .leading)

            HStack(spacing: Spacing.x2) {
                Avatar(url: user.avatarURL)
                Text(user.name)
                    .font(.ypBold22)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                Spacer(minLength: Spacing.x2)
                Text(String(user.nfts.count))
                    .font(.ypBold22)
                    .foregroundStyle(.ypBlack)
            }
            .padding(.horizontal, Spacing.x4)
            .frame(height: Constants.cardHeight)
            .background(.ypLightGrey, in: RoundedRectangle(cornerRadius: Radius.medium))
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(
            format: NSLocalizedString("Statistics.rowAccessibility", comment: ""),
            place,
            user.name,
            user.nfts.count
        )))
        .accessibilityAddTraits(.isButton)
    }
}

private struct Avatar: View {
    let url: URL?

    var body: some View {
        KFImage(url)
            .placeholder {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .foregroundStyle(.ypGrey)
            }
            .resizable()
            .scaledToFill()
            .frame(width: Constants.avatarSize, height: Constants.avatarSize)
            .clipShape(Circle())
    }
}

// MARK: - Style

private extension View {
    func statisticsRowStyle() -> some View {
        listRowInsets(EdgeInsets(
            top: Spacing.x1,
            leading: Spacing.x4,
            bottom: Spacing.x1,
            trailing: Spacing.x4
        ))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.ypWhite)
    }
}

private enum Constants {
    static let placeWidth: CGFloat = 27
    static let cardHeight: CGFloat = 80
    static let avatarSize: CGFloat = 28
}

#if DEBUG
#Preview {
    NavigationStack {
        StatisticsView(
            usersService: UsersServiceMock(delay: .seconds(1)),
            nftService: NftServiceMock()
        )
    }
}
#endif
