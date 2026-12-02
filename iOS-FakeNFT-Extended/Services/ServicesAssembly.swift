import Foundation

@Observable
@MainActor
final class ServicesAssembly {
    private let networkClient: NetworkClient
    private let nftStorage: NftStorage

    let profileService: ProfileService
    let orderService: OrderService
    let collectionsService: CollectionsService
    let currencyService: CurrencyService
    let usersService: UsersService
    let nftService: NftService

    init(
        networkClient: NetworkClient,
        nftStorage: NftStorage
    ) {
        self.networkClient = networkClient
        self.nftStorage = nftStorage
        self.profileService = ProfileServiceImpl(networkClient: networkClient)
        self.orderService = OrderServiceImpl(networkClient: networkClient)
        self.collectionsService = CollectionsServiceImpl(networkClient: networkClient)
        self.currencyService = CurrencyServiceImpl(networkClient: networkClient)
        self.usersService = UsersServiceImpl(networkClient: networkClient)
        self.nftService = NftServiceImpl(networkClient: networkClient, storage: nftStorage)
    }
}
