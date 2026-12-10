import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class CartViewModel {
    // MARK: - State

    private(set) var isLoading = false
    var error: Error?
    var undoItem: UndoToastItem?

    var sortOption: CartSortOption {
        get {
            access(keyPath: \.sortOption)
            return storedSortOption
        }
        set {
            withMutation(keyPath: \.sortOption) {
                storedSortOption = newValue
            }
        }
    }

    var sortedNfts: [Nft] {
        cartSlots.compactMap(\.nft).sorted(by: sortOption)
    }

    var loadingSlots: [NftSlot] {
        cartSlots.filter { $0.nft == nil }
    }

    var nftCount: Int {
        cartSlots.count
    }

    var totalPrice: Double {
        cartSlots.compactMap(\.nft).reduce(0) { $0 + $1.price }
    }

    var isSkeletonVisible: Bool {
        guard nftCount == 0 else { return false }
        return isLoading || userStore.loadState == .idle || userStore.loadState == .loading
    }

    var isEmpty: Bool {
        userStore.loadState == .loaded && userStore.cartIds.isEmpty
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    private var slots: [NftSlot] = []

    private var cartSlots: [NftSlot] {
        slots.filter { userStore.cartIds.contains($0.id) }
    }

    @ObservationIgnored private let userStore: UserStore
    @ObservationIgnored private let nftService: NftService
    @ObservationIgnored private var removedId: String?
    @ObservationIgnored @AppStorage private var storedSortOption: CartSortOption

    // MARK: - Init

    init(
        userStore: UserStore,
        nftService: NftService,
        defaults: UserDefaults = .standard
    ) {
        self.userStore = userStore
        self.nftService = nftService
        _storedSortOption = AppStorage(
            wrappedValue: CartSortOption.defaultValue,
            CartSortOption.storageKey,
            store: defaults
        )
    }

    // MARK: - Loading

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            try await userStore.refreshCart()
            try await syncSlots()
        } catch {
            handle(error)
        }
    }

    func syncWithCart() async {
        do {
            try await syncSlots()
        } catch {
            handle(error)
        }
    }

    // MARK: - Actions

    func remove(_ nft: Nft) {
        guard userStore.isInCart(nft.id) else { return }
        userStore.toggleCart(nft.id)
        removedId = nft.id
        undoItem = UndoToastItem(
            title: nft.name,
            subtitle: NSLocalizedString("Cart.removedTitle", comment: ""),
            imageURL: nft.images.first,
            badgeSymbol: "cart.badge.minus"
        )
    }

    func undoRemoval() async {
        guard let id = removedId else { return }
        removedId = nil
        await userStore.setInCart(true, for: id)
    }

    // MARK: - Private

    private func syncSlots() async throws {
        let cartIds = userStore.cartIds
        let knownIds = Set(slots.map(\.id))
        let newIds = cartIds.subtracting(knownIds).sorted()

        slots = slots.filter { cartIds.contains($0.id) }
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
