import StoreKit
import SwiftUI
import UIKit

struct TabBarView: View {
    @Environment(ServicesAssembly.self) private var servicesAssembly
    @Environment(UserStore.self) private var userStore
    @Environment(ReviewPrompter.self) private var reviewPrompter
    @Environment(\.requestReview) private var requestReview
    @State private var navigator = TabNavigator()
    @State private var profileRouter = Router()
    @State private var catalogRouter = Router()
    @State private var cartRouter = Router()
    @State private var statisticsRouter = Router()

    init() {
        _ = Self.appearanceConfigured
    }

    private static let appearanceConfigured: Void = configureAppearance()

    var body: some View {
        TabView(selection: tabSelection) {
            stack(router: profileRouter) {
                ProfileView(profileService: servicesAssembly.profileService, userStore: userStore)
            }
            .tabItem { Tab.profile.label }
            .tag(Tab.profile)

            stack(router: catalogRouter) {
                CatalogView(service: servicesAssembly.collectionsService)
            }
            .tabItem { Tab.catalog.label }
            .tag(Tab.catalog)

            stack(router: cartRouter) {
                CartView(userStore: userStore, nftService: servicesAssembly.nftService)
            }
            .tabItem { Tab.cart.label }
            .badge(userStore.cartIds.count)
            .tag(Tab.cart)

            stack(router: statisticsRouter) {
                StatisticsView(usersService: servicesAssembly.usersService)
            }
            .tabItem { Tab.statistics.label }
            .tag(Tab.statistics)
        }
        .tint(.ypBlue)
        .environment(navigator)
        .onChange(of: navigator.catalogRequests) {
            profileRouter.popToRoot()
            cartRouter.popToRoot()
        }
        .alert(
            Text(NSLocalizedString("Error.saveFailed", comment: "")),
            isPresented: Bindable(userStore).isSyncErrorPresented
        ) {
            Button(NSLocalizedString("Common.ok", comment: ""), role: .cancel) {}
        } message: {
            Text(NSLocalizedString("Error.saveFailedMessage", comment: ""))
        }
        .alert(
            Text(NSLocalizedString("Review.title", comment: "")),
            isPresented: Bindable(reviewPrompter).isPresented
        ) {
            Button(NSLocalizedString("Review.later", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("Review.rate", comment: "")) {
                requestReview()
            }
            .keyboardShortcut(.defaultAction)
        } message: {
            Text(NSLocalizedString("Review.message", comment: ""))
        }
    }

    // MARK: - Navigation

    private var tabSelection: Binding<Tab> {
        Binding {
            navigator.selectedTab
        } set: { newTab in
            if newTab == navigator.selectedTab {
                router(for: newTab).popToRoot()
            }
            navigator.selectedTab = newTab
        }
    }

    private func router(for tab: Tab) -> Router {
        switch tab {
        case .profile: profileRouter
        case .catalog: catalogRouter
        case .cart: cartRouter
        case .statistics: statisticsRouter
        }
    }

    private func stack<Root: View>(
        router: Router,
        @ViewBuilder root: () -> Root
    ) -> some View {
        NavigationStack(path: Bindable(router).path) {
            root()
                .appRoutes()
        }
        .environment(router)
    }

    // MARK: - Appearance

    private static func configureAppearance() {
        let activeColor = UIColor(resource: ColorResource.ypBlue)
        let inactiveColor = UIColor(resource: ColorResource.ypBlack)
        let titleFont = UIFont.ypMedium10
        let badgeColor = UIColor(resource: ColorResource.ypRed)
        let badgeTextColor = UIColor(resource: ColorResource.ypWhiteUniversal)

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(resource: ColorResource.ypWhite)
        appearance.shadowColor = .clear

        let itemAppearance = UITabBarItemAppearance()
        itemAppearance.normal.iconColor = inactiveColor
        itemAppearance.normal.titleTextAttributes = [.foregroundColor: inactiveColor, .font: titleFont]
        itemAppearance.selected.iconColor = activeColor
        itemAppearance.selected.titleTextAttributes = [.foregroundColor: activeColor, .font: titleFont]
        itemAppearance.normal.badgeBackgroundColor = badgeColor
        itemAppearance.selected.badgeBackgroundColor = badgeColor
        itemAppearance.normal.badgeTextAttributes = [.foregroundColor: badgeTextColor]
        itemAppearance.selected.badgeTextAttributes = [.foregroundColor: badgeTextColor]

        appearance.stackedLayoutAppearance = itemAppearance
        appearance.inlineLayoutAppearance = itemAppearance
        appearance.compactInlineLayoutAppearance = itemAppearance

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}

extension TabBarView {
    enum Tab: Hashable {
        case profile
        case catalog
        case cart
        case statistics

        var title: String {
            switch self {
            case .profile: NSLocalizedString("Tab.profile", comment: "")
            case .catalog: NSLocalizedString("Tab.catalog", comment: "")
            case .cart: NSLocalizedString("Tab.cart", comment: "")
            case .statistics: NSLocalizedString("Tab.statistics", comment: "")
            }
        }

        private var imageName: String {
            switch self {
            case .profile: "ic30Profile"
            case .catalog: "ic30Catalog"
            case .cart: "ic30Basket"
            case .statistics: "ic30Statistics"
            }
        }

        var label: some View {
            Label {
                Text(title)
            } icon: {
                Image(imageName)
                    .renderingMode(.template)
            }
        }
    }
}

#Preview {
    TabBarView()
        .environment(ServicesAssembly(networkClient: DefaultNetworkClient(), nftStorage: NftStorageImpl()))
        .environment(UserStore.preview())
        .environment(ReviewPrompter(isEnabled: false))
}
