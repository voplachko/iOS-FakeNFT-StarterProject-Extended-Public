import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class ProfileViewModelTests: XCTestCase {
    private let profile = Profile(
        id: "1",
        name: "Joaquin Phoenix",
        avatar: "https://example.com/avatar.png",
        description: "Дизайнер из Казани",
        website: "https://example.com",
        nfts: ["1", "2", "3"],
        likes: ["1", "2"]
    )

    private func makeViewModel(
        service: ProfileServiceStub,
        storeProfile: ProfileServiceStub? = nil,
        loadStore: Bool = true
    ) async -> (ProfileViewModel, UserStore) {
        let store = UserStore(
            profileService: storeProfile ?? ProfileServiceStub(profile: profile),
            orderService: OrderServiceStub()
        )
        if loadStore {
            await store.load()
        }
        return (ProfileViewModel(profileService: service, userStore: store), store)
    }

    func testLoadExposesProfileFields() async {
        let (viewModel, _) = await makeViewModel(service: ProfileServiceStub(profile: profile))

        await viewModel.load()

        XCTAssertEqual(viewModel.name, "Joaquin Phoenix")
        XCTAssertEqual(viewModel.description, "Дизайнер из Казани")
        XCTAssertEqual(viewModel.website, "https://example.com")
        XCTAssertEqual(viewModel.websiteURL, URL(string: "https://example.com"))
        XCTAssertEqual(viewModel.avatarURL, URL(string: "https://example.com/avatar.png"))
        XCTAssertEqual(viewModel.nftCount, 3)
        XCTAssertEqual(viewModel.favoritesCount, 2)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isSkeletonVisible)
    }

    func testWebsiteTitleDropsSchemeAndWww() async {
        let withWww = Profile(
            id: "1",
            name: "",
            avatar: "",
            description: "",
            website: "https://www.joaquinphoenix.com/",
            nfts: [],
            likes: []
        )
        let (viewModel, _) = await makeViewModel(service: ProfileServiceStub(profile: withWww))

        await viewModel.load()

        XCTAssertEqual(viewModel.websiteTitle, "joaquinphoenix.com")
    }

    func testFavoritesCountFollowsSharedStore() async {
        let (viewModel, store) = await makeViewModel(service: ProfileServiceStub(profile: profile))
        await viewModel.load()

        store.toggleLike("3")

        XCTAssertEqual(viewModel.favoritesCount, 3, "Лайк в каталоге сразу виден в профиле")
    }

    func testFavoritesCountFallsBackToProfileUntilStoreLoaded() async {
        let (viewModel, _) = await makeViewModel(
            service: ProfileServiceStub(profile: profile),
            loadStore: false
        )

        await viewModel.load()

        XCTAssertEqual(viewModel.favoritesCount, 2)
    }

    func testLoadErrorIsShownAndRetryRecovers() async {
        let service = ProfileServiceStub(profile: profile)
        await service.setShouldFailLoading(true)
        let (viewModel, _) = await makeViewModel(service: service, loadStore: false)

        await viewModel.load()

        XCTAssertTrue(viewModel.isErrorPresented)
        XCTAssertNil(viewModel.profile)
        XCTAssertEqual(viewModel.name, "")
        XCTAssertEqual(viewModel.nftCount, 0)

        await service.setShouldFailLoading(false)
        viewModel.isErrorPresented = false
        await viewModel.load()

        XCTAssertFalse(viewModel.isErrorPresented)
        XCTAssertEqual(viewModel.name, "Joaquin Phoenix")
    }

    func testLoadIfNeededLoadsOnce() async {
        let service = ProfileServiceStub(profile: profile)
        let (viewModel, _) = await makeViewModel(service: service)

        await viewModel.loadIfNeeded()
        await viewModel.loadIfNeeded()

        let count = await service.loadCount
        XCTAssertEqual(count, 1)
    }

    func testRefreshReloadsProfile() async {
        let service = ProfileServiceStub(profile: profile)
        let (viewModel, _) = await makeViewModel(service: service)
        await viewModel.loadIfNeeded()

        await viewModel.load()

        let count = await service.loadCount
        XCTAssertEqual(count, 2)
    }
}
