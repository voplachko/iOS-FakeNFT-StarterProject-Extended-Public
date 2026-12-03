import Foundation
import Observation

@MainActor
@Observable
final class FavoritesViewModel {
    // MARK: - State

    private(set) var isLoading = false
    var error: Error?
    var undoItem: UndoToastItem?

    var nfts: [Nft] {
        favoriteSlots.compactMap(\.nft)
    }

    var loadingSlots: [NftSlot] {
        favoriteSlots.filter { $0.nft == nil }
    }

    var isEmpty: Bool {
        userStore.loadState == .loaded && userStore.likedIds.isEmpty
    }

    var isSkeletonVisible: Bool {
        guard favoriteSlots.isEmpty, !isEmpty else { return false }
        return isLoading || userStore.loadState == .idle || userStore.loadState == .loading
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    private var slots: [NftSlot] = []

    private var favoriteSlots: [NftSlot] {
        slots.filter { userStore.likedIds.contains($0.id) }
    }

    @ObservationIgnored private let userStore: UserStore
    @ObservationIgnored private let nftService: NftService
    @ObservationIgnored private var removedId: String?

    // MARK: - Init

    init(userStore: UserStore, nftService: NftService) {
        self.userStore = userStore
        self.nftService = nftService
    }

    // MARK: - Loading

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            try await ensureStoreLoaded()
            try await syncSlots()
        } catch {
            handle(error)
        }
    }

    func syncWithLikes() async {
        do {
            try await syncSlots()
        } catch {
            handle(error)
        }
    }

    // MARK: - Undo

    func didRemove(_ nft: Nft) {
        removedId = nft.id
        undoItem = UndoToastItem(
            title: nft.name,
            subtitle: NSLocalizedString("Favorites.removedTitle", comment: ""),
            imageURL: nft.images.first,
            badgeSymbol: "heart.slash.fill"
        )
    }

    func undoRemoval() async {
        guard let id = removedId else { return }
        removedId = nil
        await userStore.setLiked(true, for: id)
    }

    // MARK: - Private

    private func ensureStoreLoaded() async throws {
        guard userStore.loadState != .loaded else { return }
        await userStore.load()
        if let loadError = userStore.loadError {
            throw loadError
        }
    }

    private func syncSlots() async throws {
        let likedIds = userStore.likedIds
        let knownIds = Set(slots.map(\.id))
        let newIds = likedIds.subtracting(knownIds).sorted()

        slots = slots.filter { likedIds.contains($0.id) }
            + NftSlot.placeholders(for: newIds)
        guard !newIds.isEmpty else { return }

        for try await update in nftService.nftUpdates(ids: newIds) {
            let nft = update.nft
            if let index = slots.firstIndex(where: { $0.id == nft.id }) {
                slots[index] = .loaded(nft)
            }
        }
    }

    private func handle(_ error: Error) {
        slots.removeAll { $0.nft == nil }
        guard !error.isCancellation else { return }
        self.error = error
    }
}
