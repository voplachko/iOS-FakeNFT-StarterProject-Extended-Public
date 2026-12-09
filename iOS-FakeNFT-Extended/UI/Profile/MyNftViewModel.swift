import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class MyNftViewModel {
    // MARK: - State

    private(set) var slots: [NftSlot] = []
    private(set) var isLoading = false
    var error: Error?

    var sortOption: MyNftSortOption {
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
        slots.compactMap(\.nft).sorted(by: sortOption)
    }

    var loadingSlots: [NftSlot] {
        slots.filter { $0.nft == nil }
    }

    var isEmpty: Bool {
        nftIds.isEmpty
    }

    var isSkeletonVisible: Bool {
        isLoading && slots.isEmpty
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    private var nftIds: [String] {
        userStore.profile?.nfts ?? []
    }

    @ObservationIgnored private let userStore: UserStore
    @ObservationIgnored private let nftService: NftService
    @ObservationIgnored @AppStorage private var storedSortOption: MyNftSortOption
    @ObservationIgnored private var hasLoaded = false

    // MARK: - Init

    init(
        userStore: UserStore,
        nftService: NftService,
        defaults: UserDefaults = .standard
    ) {
        self.userStore = userStore
        self.nftService = nftService
        _storedSortOption = AppStorage(
            wrappedValue: MyNftSortOption.defaultValue,
            MyNftSortOption.storageKey,
            store: defaults
        )
    }

    // MARK: - Loading

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load()
    }

    func load() async {
        let ids = nftIds
        guard !isLoading, !ids.isEmpty else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        slots = NftSlot.placeholders(for: ids, keeping: slots)
        do {
            for try await update in nftService.nftUpdates(ids: ids) {
                slots[update.index] = .loaded(update.nft)
            }
            hasLoaded = true
        } catch {
            slots.removeAll { $0.nft == nil }
            guard !error.isCancellation else { return }
            self.error = error
        }
    }
}
