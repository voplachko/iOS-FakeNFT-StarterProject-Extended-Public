import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class StatisticsViewModel {
    static let defaultPageSize = 20
    static let defaultPrefetchDistance = 5

    // MARK: - State

    private(set) var users: [User] = []
    private(set) var isLoading = false
    private(set) var isLoadingNextPage = false
    private(set) var hasMorePages = true
    var error: Error?

    var sortOption: StatisticsSortOption {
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

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    @ObservationIgnored private let usersService: UsersService
    @ObservationIgnored private let pageSize: Int
    @ObservationIgnored private let prefetchDistance: Int
    @ObservationIgnored @AppStorage private var storedSortOption: StatisticsSortOption
    @ObservationIgnored private var nextPage = 0
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var loadedSortOption: StatisticsSortOption?

    // MARK: - Init

    init(
        usersService: UsersService,
        pageSize: Int = StatisticsViewModel.defaultPageSize,
        prefetchDistance: Int = StatisticsViewModel.defaultPrefetchDistance,
        defaults: UserDefaults = .standard
    ) {
        self.usersService = usersService
        self.pageSize = pageSize
        self.prefetchDistance = prefetchDistance
        _storedSortOption = AppStorage(
            wrappedValue: StatisticsSortOption.defaultValue,
            StatisticsSortOption.storageKey,
            store: defaults
        )
    }

    // MARK: - Loading

    func loadFirstPageIfNeeded() async {
        guard loadedSortOption != sortOption || users.isEmpty else { return }
        await reload()
    }

    func reload() async {
        generation += 1
        let currentGeneration = generation
        let sort = sortOption

        nextPage = 0
        hasMorePages = true
        isLoadingNextPage = false
        isLoading = true
        error = nil
        defer {
            if currentGeneration == generation {
                isLoading = false
            }
        }

        do {
            let page = try await usersService.loadUsers(
                page: 0,
                size: pageSize,
                sortBy: sort.sortQuery
            )
            guard currentGeneration == generation else { return }
            users = []
            append(page)
            loadedSortOption = sort
        } catch {
            guard currentGeneration == generation, !error.isCancellation else { return }
            self.error = error
        }
    }

    func loadNextPage() async {
        guard hasMorePages, !isLoading, !isLoadingNextPage, loadedSortOption != nil else { return }
        let currentGeneration = generation
        let page = nextPage
        isLoadingNextPage = true
        defer {
            if currentGeneration == generation {
                isLoadingNextPage = false
            }
        }

        do {
            let users = try await usersService.loadUsers(
                page: page,
                size: pageSize,
                sortBy: sortOption.sortQuery
            )
            guard currentGeneration == generation else { return }
            append(users)
        } catch {
            guard currentGeneration == generation, !error.isCancellation else { return }
            self.error = error
        }
    }

    func retry() async {
        if users.isEmpty {
            await reload()
        } else {
            await loadNextPage()
        }
    }

    func loadMoreIfNeeded(after user: User) async {
        guard let index = users.firstIndex(where: { $0.id == user.id }),
              index >= users.count - prefetchDistance
        else { return }
        await loadNextPage()
    }

    func place(of user: User) -> Int {
        (users.firstIndex(where: { $0.id == user.id }) ?? 0) + 1
    }

    // MARK: - Private

    private func append(_ page: [User]) {
        let knownIds = Set(users.map(\.id))
        users += page.filter { !knownIds.contains($0.id) }
        nextPage += 1
        hasMorePages = page.count == pageSize
    }
}
