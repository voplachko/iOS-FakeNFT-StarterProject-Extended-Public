import Foundation
import Observation

@MainActor
@Observable
final class CollectionViewModel {
    // MARK: - State

    private(set) var collection: NftCollection
    private(set) var slots: [NftSlot] = []
    private(set) var isLoading = false
    var error: Error?

    var nfts: [Nft] {
        slots.compactMap(\.nft)
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    @ObservationIgnored private let collectionsService: CollectionsService
    @ObservationIgnored private let nftService: NftService
    @ObservationIgnored private var hasLoaded = false

    // MARK: - Init

    init(
        collection: NftCollection,
        collectionsService: CollectionsService,
        nftService: NftService
    ) {
        self.collection = collection
        self.collectionsService = collectionsService
        self.nftService = nftService
    }

    // MARK: - Loading

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load()
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        let knownIds = collection.nfts
        async let freshCollection = collectionsService.loadCollection(id: collection.id)
        do {
            try await loadSlots(ids: knownIds)

            if let fresh = try? await freshCollection {
                collection = fresh
                if fresh.nfts != knownIds {
                    try await loadSlots(ids: fresh.nfts)
                }
            }
            hasLoaded = true
        } catch {
            slots.removeAll { $0.nft == nil }
            guard !error.isCancellation else { return }
            self.error = error
        }
    }

    // MARK: - Private

    private func loadSlots(ids: [String]) async throws {
        slots = NftSlot.placeholders(for: ids, keeping: slots)
        for try await update in nftService.nftUpdates(ids: ids) {
            slots[update.index] = .loaded(update.nft)
        }
    }
}
