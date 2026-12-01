import Kingfisher
import SwiftUI

struct UserCardView: View {
    @State private var viewModel: UserCardViewModel
    private let nftService: NftService

    init(user: User, usersService: UsersService, nftService: NftService) {
        _viewModel = State(initialValue: UserCardViewModel(user: user, usersService: usersService))
        self.nftService = nftService
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                if !viewModel.user.description.isEmpty {
                    Text(viewModel.user.description)
                        .font(.ypRegular13)
                        .foregroundStyle(.ypBlack)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.x5)
                }
                if let url = viewModel.user.websiteURL {
                    websiteButton(url: url)
                        .padding(.top, Spacing.x7)
                }
                collectionLink
                    .padding(.top, Spacing.x10)
            }
            .padding(.horizontal, Spacing.x4)
            .padding(.top, Spacing.x5)
        }
        .scrollIndicators(.hidden)
        .background(.ypWhite)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.refreshIfNeeded() }
    }

    // MARK: - Parts

    private var header: some View {
        HStack(spacing: Spacing.x4) {
            KFImage(viewModel.user.avatarURL)
                .placeholder {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .foregroundStyle(.ypGrey)
                }
                .resizable()
                .scaledToFill()
                .frame(width: Constants.avatarSize, height: Constants.avatarSize)
                .clipShape(Circle())
                .accessibilityHidden(true)

            Text(viewModel.user.name)
                .font(.ypBold22)
                .foregroundStyle(.ypBlack)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func websiteButton(url: URL) -> some View {
        NavigationLink {
            WebScreen(url: url)
        } label: {
            Text(NSLocalizedString("UserCard.website", comment: ""))
                .font(.ypRegular15)
                .foregroundStyle(.ypBlack)
                .frame(maxWidth: .infinity, minHeight: Constants.websiteButtonHeight)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.large)
                        .strokeBorder(Color.ypBlack, lineWidth: Constants.borderWidth)
                }
                .contentShape(RoundedRectangle(cornerRadius: Radius.large))
        }
        .buttonStyle(.plain)
    }

    private var collectionLink: some View {
        NavigationLink {
            UserCollectionView(nftIds: viewModel.user.nfts, nftService: nftService)
        } label: {
            HStack {
                Text(collectionTitle)
                    .font(.ypBold17)
                    .foregroundStyle(.ypBlack)
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.ypBold17)
                    .foregroundStyle(.ypBlack)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Constants.collectionRowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var collectionTitle: String {
        String(
            format: NSLocalizedString("UserCard.collection", comment: ""),
            viewModel.nftCount
        )
    }
}

private enum Constants {
    static let avatarSize: CGFloat = 70
    static let websiteButtonHeight: CGFloat = 40
    static let borderWidth: CGFloat = 1
    static let collectionRowHeight: CGFloat = 54
}

#if DEBUG
#Preview {
    NavigationStack {
        UserCardView(
            user: User.previews[0],
            usersService: UsersServiceMock(),
            nftService: NftServiceMock()
        )
    }
}
#endif
