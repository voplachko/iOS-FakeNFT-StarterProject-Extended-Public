import Kingfisher
import SwiftUI

struct ProfileView: View {
    @State private var viewModel: ProfileViewModel
    @State private var isEditorPresented = false
    @Environment(Router.self) private var router

    init(profileService: ProfileService, userStore: UserStore) {
        _viewModel = State(initialValue: ProfileViewModel(
            profileService: profileService,
            userStore: userStore
        ))
    }

    var body: some View {
        List {
            if viewModel.isSkeletonVisible {
                ProfileSkeleton()
                    .profileRowStyle()
            } else if viewModel.profile != nil {
                info
                    .padding(.bottom, Constants.linksTopPadding)
                    .profileRowStyle()
                ProfileLinkRow(
                    title: String(
                        format: NSLocalizedString("Profile.myNfts", comment: ""),
                        viewModel.nftCount
                    ),
                    route: .myNfts(nftIds: viewModel.profile?.nfts ?? [])
                )
                .profileRowStyle()
                ProfileLinkRow(
                    title: String(
                        format: NSLocalizedString("Profile.favorites", comment: ""),
                        viewModel.favoritesCount
                    ),
                    route: .favorites
                )
                .profileRowStyle()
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
        .background(.ypWhite)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                editButton
            }
        }
        .refreshable { await viewModel.load() }
        .loadErrorAlert(isPresented: $viewModel.isErrorPresented) {
            await viewModel.load()
        }
        .sheet(isPresented: $isEditorPresented) {
            PlaceholderView(title: NSLocalizedString("Profile.edit", comment: ""))
        }
        .task { await viewModel.loadIfNeeded() }
    }

    // MARK: - Parts

    private var editButton: some View {
        Button {
            isEditorPresented = true
        } label: {
            Image(systemName: "square.and.pencil")
                .font(.system(size: Constants.editIconSize, weight: .regular))
                .foregroundStyle(.ypBlack)
        }
        .disabled(viewModel.profile == nil)
        .accessibilityLabel(Text(NSLocalizedString("Profile.edit", comment: "")))
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if !viewModel.description.isEmpty {
                Text(viewModel.description)
                    .font(.ypRegular13)
                    .foregroundStyle(.ypBlack)
                    .lineSpacing(Constants.descriptionLineSpacing)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.x5)
            }
            if let url = viewModel.websiteURL {
                Button {
                    router.push(.website(url))
                } label: {
                    Text(viewModel.websiteTitle)
                        .font(.ypRegular15)
                        .foregroundStyle(.ypBlue)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                .padding(.top, Spacing.x2)
                .accessibilityAddTraits(.isLink)
            }
        }
    }

    private var header: some View {
        HStack(spacing: Spacing.x4) {
            KFImage(viewModel.avatarURL)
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

            Text(viewModel.name)
                .font(.ypBold22)
                .foregroundStyle(.ypBlack)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

// MARK: - Rows

private struct ProfileLinkRow: View {
    let title: String
    let route: AppRoute

    var body: some View {
        HStack {
            Text(title)
                .font(.ypBold17)
                .foregroundStyle(.ypBlack)
                .contentTransition(.numericText())
            Spacer()
            Image(systemName: "chevron.forward")
                .font(.ypBold17)
                .foregroundStyle(.ypBlack)
                .accessibilityHidden(true)
        }
        .frame(minHeight: Constants.linkRowHeight)
        .contentShape(Rectangle())
        .background {
            NavigationLink(value: route) { EmptyView() }
                .opacity(0)
        }
        .animation(.snappy, value: title)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

private struct ProfileSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.x4) {
                SkeletonBlock(cornerRadius: Constants.avatarSize / 2)
                    .frame(width: Constants.avatarSize, height: Constants.avatarSize)
                SkeletonLine(width: Constants.skeletonNameWidth, height: Constants.skeletonNameHeight)
            }
            VStack(alignment: .leading, spacing: Spacing.x2) {
                SkeletonLine(width: Constants.skeletonDescriptionWidth)
                SkeletonLine(width: Constants.skeletonDescriptionWidth)
                SkeletonLine(width: Constants.skeletonShortDescriptionWidth)
            }
            .padding(.top, Spacing.x5)
            SkeletonLine(width: Constants.skeletonWebsiteWidth)
                .padding(.top, Spacing.x3)
            VStack(alignment: .leading, spacing: Spacing.x10) {
                SkeletonLine(width: Constants.skeletonLinkWidth)
                SkeletonLine(width: Constants.skeletonLinkWidth)
            }
            .padding(.top, Constants.linksTopPadding + Spacing.x4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(NSLocalizedString("Common.loading", comment: "")))
    }
}

// MARK: - Style

private extension View {
    func profileRowStyle() -> some View {
        listRowInsets(EdgeInsets(
            top: 0,
            leading: Spacing.x4,
            bottom: 0,
            trailing: Spacing.x4
        ))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.ypWhite)
    }
}

private enum Constants {
    static let avatarSize: CGFloat = 70
    static let editIconSize: CGFloat = 22
    static let descriptionLineSpacing: CGFloat = 5
    static let linksTopPadding: CGFloat = 40
    static let linkRowHeight: CGFloat = 54
    static let skeletonNameWidth: CGFloat = 180
    static let skeletonNameHeight: CGFloat = 22
    static let skeletonDescriptionWidth: CGFloat = 280
    static let skeletonShortDescriptionWidth: CGFloat = 180
    static let skeletonWebsiteWidth: CGFloat = 140
    static let skeletonLinkWidth: CGFloat = 160
}

#if DEBUG
#Preview {
    let store = UserStore.preview()
    NavigationStack {
        ProfileView(profileService: ProfileServiceMock(), userStore: store)
            .appRoutes()
    }
    .environment(Router())
    .environment(store)
    .environment(ServicesAssembly(networkClient: DefaultNetworkClient(), nftStorage: NftStorageImpl()))
    .task { await store.load() }
}
#endif
