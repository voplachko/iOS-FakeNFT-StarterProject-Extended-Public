import XCTest
@testable import iOS_FakeNFT_Extended

struct StubError: Error {}

/// Профиль, который умеет падать на PUT.
actor ProfileServiceStub: ProfileService {
    var shouldFail = false
    var shouldFailLoading = false
    private(set) var sentLikes: [[String]] = []
    private(set) var loadCount = 0
    private var profile: Profile

    init(
        profile: Profile = Profile(
            id: "1",
            name: "",
            avatar: "",
            description: "",
            website: "",
            nfts: [],
            likes: ["1"]
        )
    ) {
        self.profile = profile
    }

    func setShouldFail(_ value: Bool) { shouldFail = value }

    func setShouldFailLoading(_ value: Bool) { shouldFailLoading = value }

    func loadProfile() async throws -> Profile {
        loadCount += 1
        if shouldFailLoading { throw StubError() }
        return profile
    }

    func updateLikes(_ ids: [String]) async throws -> Profile {
        sentLikes.append(ids)
        if shouldFail { throw StubError() }
        return profile
    }

    func updateProfile(name: String?, description: String?, website: String?, avatar: String?) async throws -> Profile {
        profile
    }
}

actor OrderServiceStub: OrderService {
    var shouldFail = false
    private(set) var sentNfts: [[String]] = []
    private var nfts: [String]

    init(nfts: [String] = ["10", "11"]) {
        self.nfts = nfts
    }

    func setShouldFail(_ value: Bool) { shouldFail = value }

    func setServerNfts(_ value: [String]) { nfts = value }

    func loadOrder() async throws -> Order {
        if shouldFail { throw StubError() }
        return Order(id: "1", nfts: nfts)
    }

    func updateOrder(nfts: [String]) async throws -> Order {
        sentNfts.append(nfts)
        if shouldFail { throw StubError() }
        self.nfts = nfts
        return Order(id: "1", nfts: nfts)
    }
}
