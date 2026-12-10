import Foundation
import Observation

@MainActor
@Observable
final class UserStore {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed
    }

    private(set) var profile: Profile?
    private(set) var likedIds: Set<String> = []
    private(set) var cartIds: Set<String> = []
    private(set) var loadState: LoadState = .idle

    private(set) var pendingLikeIds: Set<String> = []
    private(set) var pendingCartIds: Set<String> = []

    private(set) var loadError: Error?
    var syncError: Error?

    var isSyncErrorPresented: Bool {
        get { syncError != nil }
        set { if !newValue { syncError = nil } }
    }

    private let profileService: ProfileService
    private let orderService: OrderService
    @ObservationIgnored private var likesSync: Task<Void, Never>?
    @ObservationIgnored private var cartSync: Task<Void, Never>?

    init(profileService: ProfileService, orderService: OrderService) {
        self.profileService = profileService
        self.orderService = orderService
    }

    // MARK: - Queries

    func isLiked(_ id: String) -> Bool {
        likedIds.contains(id)
    }

    func isInCart(_ id: String) -> Bool {
        cartIds.contains(id)
    }

    func isLikePending(_ id: String) -> Bool {
        pendingLikeIds.contains(id)
    }

    func isCartPending(_ id: String) -> Bool {
        pendingCartIds.contains(id)
    }

    func canToggleLike(_ id: String) -> Bool {
        isInteractive && !isLikePending(id)
    }

    func canToggleCart(_ id: String) -> Bool {
        isInteractive && !isCartPending(id)
    }

    private var isInteractive: Bool {
        loadState == .loaded || loadState == .failed
    }

    // MARK: - Loading

    func load() async {
        guard loadState != .loading else { return }
        loadState = .loading
        loadError = nil
        do {
            async let profileRequest = profileService.loadProfile()
            async let orderRequest = orderService.loadOrder()
            let (loadedProfile, loadedOrder) = try await (profileRequest, orderRequest)
            profile = loadedProfile
            likedIds = Set(loadedProfile.likes)
            cartIds = Set(loadedOrder.nfts)
            loadState = .loaded
        } catch {
            AppLog.store.error("Initial load failed: \(error.localizedDescription, privacy: .public)")
            loadError = error
            loadState = .failed
        }
    }

    func setLiked(_ liked: Bool, for id: String) async {
        await likesSync?.value
        guard isLiked(id) != liked else { return }
        await toggleLike(id)?.value
    }

    func setInCart(_ inCart: Bool, for id: String) async {
        await cartSync?.value
        guard isInCart(id) != inCart else { return }
        await toggleCart(id)?.value
    }

    func applyProfile(_ profile: Profile) {
        self.profile = profile
    }

    func refreshCart() async throws {
        guard loadState == .loaded else {
            await load()
            if let loadError { throw loadError }
            return
        }
        guard pendingCartIds.isEmpty else { return }
        let order = try await orderService.loadOrder()
        guard pendingCartIds.isEmpty else { return }
        cartIds = Set(order.nfts)
    }

    func clearCart() async throws {
        await cartSync?.value
        let previous = cartIds
        cartIds = []
        do {
            _ = try await orderService.updateOrder(nfts: [])
        } catch {
            cartIds = previous
            throw error
        }
    }

    // MARK: - Mutations

    @discardableResult
    func toggleLike(_ id: String) -> Task<Void, Never>? {
        let service = profileService
        return toggle(
            id,
            in: \.likedIds,
            pending: \.pendingLikeIds,
            queue: \.likesSync
        ) { ids in
            _ = try await service.updateLikes(ids.sorted())
        }
    }

    @discardableResult
    func toggleCart(_ id: String) -> Task<Void, Never>? {
        let service = orderService
        return toggle(
            id,
            in: \.cartIds,
            pending: \.pendingCartIds,
            queue: \.cartSync
        ) { ids in
            _ = try await service.updateOrder(nfts: ids.sorted())
        }
    }

    // MARK: - Private

    private typealias IdsKeyPath = ReferenceWritableKeyPath<UserStore, Set<String>>

    private func toggle(
        _ id: String,
        in ids: IdsKeyPath,
        pending: IdsKeyPath,
        queue: ReferenceWritableKeyPath<UserStore, Task<Void, Never>?>,
        send: @escaping (Set<String>) async throws -> Void
    ) -> Task<Void, Never>? {
        switch loadState {
        case .loaded:
            break
        case .failed:
            return reloadAfterFailedStart()
        case .idle, .loading:
            return nil
        }
        guard !self[keyPath: pending].contains(id) else { return nil }

        let wasMember = self[keyPath: ids].contains(id)
        setMembership(
            of: id,
            in: ids,
            to: !wasMember
        )
        self[keyPath: pending].insert(id)

        let previous = self[keyPath: queue]
        let task = Task { [weak self] in
            await previous?.value
            guard let self else { return }
            do {
                try await send(self[keyPath: ids])
            } catch {
                setMembership(
                    of: id,
                    in: ids,
                    to: wasMember
                )
                if !error.isCancellation {
                    let reason = error.localizedDescription
                    AppLog.store.error("Sync failed, change rolled back: \(reason, privacy: .public)")
                    syncError = error
                }
            }
            self[keyPath: pending].remove(id)
        }
        self[keyPath: queue] = task
        return task
    }

    private func reloadAfterFailedStart() -> Task<Void, Never> {
        Task { [weak self] in
            guard let self else { return }
            await load()
            if loadState == .failed {
                syncError = loadError
            }
        }
    }

    private func setMembership(
        of id: String,
        in keyPath: IdsKeyPath,
        to isMember: Bool
    ) {
        if isMember {
            self[keyPath: keyPath].insert(id)
        } else {
            self[keyPath: keyPath].remove(id)
        }
    }
}

#if DEBUG
extension UserStore {
    static func preview(
        profile: Profile = .preview,
        order: Order = .preview
    ) -> UserStore {
        UserStore(
            profileService: ProfileServiceMock(profile: profile),
            orderService: OrderServiceMock(order: order)
        )
    }
}
#endif
