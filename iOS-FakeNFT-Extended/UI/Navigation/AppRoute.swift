import SwiftUI

enum AppRoute: Hashable {
    case collection(NftCollection)
    case website(URL)
    case payment
    case user(User)
    case userCollection(nftIds: [String])
    case myNfts
    case favorites
    case editProfile(Profile)
}

@MainActor
@Observable
final class Router {
    var path: [AppRoute] = []

    func push(_ route: AppRoute) {
        path.append(route)
    }

    func pop() {
        _ = path.popLast()
    }

    func popToRoot() {
        path.removeAll()
    }
}

@MainActor
@Observable
final class TabNavigator {
    var selectedTab: TabBarView.Tab = .catalog
    private(set) var catalogRequests = 0

    func openCatalog() {
        selectedTab = .catalog
        catalogRequests += 1
    }
}

extension View {
    func appRoutes() -> some View {
        modifier(AppRoutesModifier())
    }
}

// MARK: - Destinations

private struct AppRoutesModifier: ViewModifier {
    @Environment(ServicesAssembly.self) private var services
    @Environment(UserStore.self) private var userStore
    @Environment(Router.self) private var router
    @Environment(ReviewPrompter.self) private var reviewPrompter: ReviewPrompter?
    @Namespace private var zoomNamespace

    func body(content: Content) -> some View {
        content
            .environment(\.zoomNamespace, zoomNamespace)
            .navigationDestination(for: AppRoute.self) { route in
                destination(for: route)
                    .toolbar(.hidden, for: .tabBar)
                    .environment(\.zoomNamespace, zoomNamespace)
            }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .collection(let collection):
            CollectionView(
                collection: collection,
                collectionsService: services.collectionsService,
                nftService: services.nftService
            )
            .zoomTransition(sourceID: collection.id, in: zoomNamespace)
        case .website(let url):
            WebScreen(url: url)
        case .payment:
            CurrencyView(
                currencyService: services.currencyService,
                userStore: userStore,
                onPaymentFinished: {
                    router.popToRoot()
                    Task { await reviewPrompter?.purchaseCompleted() }
                }
            )
        case .user(let user):
            UserCardView(user: user, usersService: services.usersService)
        case .userCollection(let nftIds):
            UserCollectionView(nftIds: nftIds, nftService: services.nftService)
        case .myNfts:
            MyNftView(userStore: userStore, nftService: services.nftService)
        case .favorites:
            FavoritesView(userStore: userStore, nftService: services.nftService)
        case .editProfile(let profile):
            ProfileEditView(
                profile: profile,
                profileService: services.profileService
            ) { saved in
                userStore.applyProfile(saved)
                router.pop()
            }
        }
    }
}
