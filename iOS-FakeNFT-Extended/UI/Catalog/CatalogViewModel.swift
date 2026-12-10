import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class CatalogViewModel {
    // MARK: - State

    private(set) var collections: [NftCollection] = []
    private(set) var isLoading = false
    var error: Error?
    var searchText = ""

    var sortOption: CatalogSortOption {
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

    var sortedCollections: [NftCollection] {
        collections
            .filter { $0.name.matches(searchQuery) }
            .sorted(by: sortOption)
    }

    var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isSearchEmpty: Bool {
        !searchQuery.isEmpty && !collections.isEmpty && sortedCollections.isEmpty
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    @ObservationIgnored private let service: CollectionsService
    @ObservationIgnored @AppStorage private var storedSortOption: CatalogSortOption
    @ObservationIgnored private var hasLoaded = false

    // MARK: - Init

    init(service: CollectionsService, defaults: UserDefaults = .standard) {
        self.service = service
        _storedSortOption = AppStorage(
            wrappedValue: CatalogSortOption.defaultValue,
            CatalogSortOption.storageKey,
            store: defaults
        )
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

        do {
            collections = try await service.loadCollections()
            hasLoaded = true
        } catch {
            guard !error.isCancellation else { return }
            self.error = error
        }
    }
}
