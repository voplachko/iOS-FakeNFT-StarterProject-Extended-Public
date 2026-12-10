import Foundation
import Observation

@MainActor
@Observable
final class UserCollectionViewModel {
    // MARK: - State

    private(set) var slots: [NftSlot] = []
    private(set) var isLoading = false
    var error: Error?

    var isEmpty: Bool {
        nftIds.isEmpty
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    @ObservationIgnored private let nftIds: [String]
    @ObservationIgnored private let nftService: NftService
    @ObservationIgnored private var hasLoaded = false

    // MARK: - Init

    init(nftIds: [String], nftService: NftService) {
        self.nftIds = nftIds
        self.nftService = nftService
    }

    // MARK: - Loading

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load()
    }

    func load() async {
        guard !isLoading, !nftIds.isEmpty else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        slots = NftSlot.placeholders(for: nftIds, keeping: slots)
        do {
            for try await update in nftService.nftUpdates(ids: nftIds) {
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
