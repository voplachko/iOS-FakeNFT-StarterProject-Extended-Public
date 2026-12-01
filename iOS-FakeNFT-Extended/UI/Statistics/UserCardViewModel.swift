import Foundation
import Observation

@MainActor
@Observable
final class UserCardViewModel {
    // MARK: - State

    private(set) var user: User

    var nftCount: Int {
        user.nfts.count
    }

    @ObservationIgnored private let usersService: UsersService
    @ObservationIgnored private var hasRefreshed = false

    // MARK: - Init

    init(user: User, usersService: UsersService) {
        self.user = user
        self.usersService = usersService
    }

    // MARK: - Loading

    func refreshIfNeeded() async {
        guard !hasRefreshed else { return }
        guard let fresh = try? await usersService.loadUser(id: user.id) else { return }
        user = fresh
        hasRefreshed = true
    }
}
