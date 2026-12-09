import Foundation

@Observable
@MainActor
final class ServicesAssembly {
    let profileService: ProfileService
    let orderService: OrderService
    let collectionsService: CollectionsService
    let currencyService: CurrencyService
    let usersService: UsersService
    let nftService: NftService

    init(
        profileService: ProfileService,
        orderService: OrderService,
        collectionsService: CollectionsService,
        currencyService: CurrencyService,
        usersService: UsersService,
        nftService: NftService
    ) {
        self.profileService = profileService
        self.orderService = orderService
        self.collectionsService = collectionsService
        self.currencyService = currencyService
        self.usersService = usersService
        self.nftService = nftService
    }

    convenience init(
        networkClient: NetworkClient,
        nftStorage: NftStorage
    ) {
        self.init(
            profileService: ProfileServiceImpl(networkClient: networkClient),
            orderService: OrderServiceImpl(networkClient: networkClient),
            collectionsService: CollectionsServiceImpl(networkClient: networkClient),
            currencyService: CurrencyServiceImpl(networkClient: networkClient),
            usersService: UsersServiceImpl(networkClient: networkClient),
            nftService: NftServiceImpl(networkClient: networkClient, storage: nftStorage)
        )
    }
}

// MARK: - UI tests

#if DEBUG
enum LaunchArguments {
    static let uiTesting = "-ui-testing"
    static let showOnboarding = "-show-onboarding"

    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains(uiTesting)
    }

    static var showsOnboarding: Bool {
        ProcessInfo.processInfo.arguments.contains(showOnboarding)
    }
}

extension ServicesAssembly {
    static func uiTesting() -> ServicesAssembly {
        ServicesAssembly(
            profileService: ProfileServiceMock(profile: Profile(
                id: Profile.preview.id,
                name: Profile.preview.name,
                avatar: Profile.preview.avatar,
                description: Profile.preview.description,
                website: Profile.preview.website,
                nfts: [],
                likes: []
            )),
            orderService: OrderServiceMock(order: Order(id: "1", nfts: [])),
            collectionsService: CollectionsServiceMock(),
            currencyService: CurrencyServiceMock(),
            usersService: UsersServiceMock(),
            nftService: NftServiceMock()
        )
    }
}
#endif
