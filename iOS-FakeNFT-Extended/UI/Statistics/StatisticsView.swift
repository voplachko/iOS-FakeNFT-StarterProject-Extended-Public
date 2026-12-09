import Kingfisher
import SwiftUI

struct StatisticsView: View {
    @State private var viewModel: StatisticsViewModel

    init(usersService: UsersService) {
        _viewModel = State(initialValue: StatisticsViewModel(usersService: usersService))
    }

    var body: some View {
        List {
            if isSkeletonVisible {
                skeletonRows(count: Constants.skeletonCount)
            }
            ForEach(viewModel.users) { user in
                StatisticsRow(place: viewModel.place(of: user), user: user)
                    .background {
                        NavigationLink(value: AppRoute.user(user)) { EmptyView() }
                            .opacity(0)
                    }
                    .statisticsRowStyle()
                    .onAppear {
                        Task { await viewModel.loadMoreIfNeeded(after: user) }
                    }
            }
            if viewModel.isLoadingNextPage {
                skeletonRows(count: Constants.nextPageSkeletonCount)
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
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .sortable(selection: $viewModel.sortOption)
        .refreshable { await viewModel.reload() }
        .prefetchImages(
            viewModel.users.compactMap(\.avatarURL),
            maxPointSize: ImageLoading.TargetSize.smallAvatar
        )
        .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
            await viewModel.retry()
        }
        .task(id: viewModel.sortOption) { await viewModel.loadFirstPageIfNeeded() }
    }

    private var isSkeletonVisible: Bool {
        viewModel.isLoading && viewModel.users.isEmpty
    }

    private func skeletonRows(count: Int) -> some View {
        ForEach(0..<count, id: \.self) { _ in
            StatisticsSkeletonRow()
                .statisticsRowStyle()
        }
    }
}

// MARK: - Row

private struct StatisticsRow: View {
    let place: Int
    let user: User

    var body: some View {
        HStack(spacing: Spacing.x2) {
            Text(String(place))
                .ypFont(.regular15)
                .foregroundStyle(.ypBlack)
                .frame(minWidth: Constants.placeWidth, alignment: .leading)

            HStack(spacing: Spacing.x2) {
                Avatar(url: user.avatarURL)
                Text(user.name)
                    .ypFont(.bold22)
                    .foregroundStyle(.ypBlack)
                    .lineLimit(1)
                Spacer(minLength: Spacing.x2)
                Text(String(user.nfts.count))
                    .ypFont(.bold22)
                    .foregroundStyle(.ypBlack)
            }
            .padding(.horizontal, Spacing.x4)
            .padding(.vertical, Spacing.x3)
            .frame(minHeight: Constants.cardHeight)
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

private struct StatisticsSkeletonRow: View {
    var body: some View {
        HStack(spacing: Spacing.x2) {
            SkeletonLine(width: Constants.skeletonPlaceWidth)
                .frame(minWidth: Constants.placeWidth, alignment: .leading)
            SkeletonBlock()
                .frame(height: Constants.cardHeight)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(NSLocalizedString("Common.loading", comment: "")))
    }
}

private struct Avatar: View {
    let url: URL?

    var body: some View {
        KFImage(url)
            .downsampled(to: ImageLoading.TargetSize.smallAvatar)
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
    static let skeletonPlaceWidth: CGFloat = 16
    static let skeletonCount = 8
    static let nextPageSkeletonCount = 2
}

#if DEBUG
#Preview {
    NavigationStack {
        StatisticsView(usersService: UsersServiceMock(delay: .seconds(1)))
    }
}
#endif
