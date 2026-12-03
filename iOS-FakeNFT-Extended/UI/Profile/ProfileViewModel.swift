import Foundation
import Observation

@MainActor
@Observable
final class ProfileViewModel {
    // MARK: - State

    private(set) var isLoading = false
    var error: Error?

    var profile: Profile? {
        userStore.profile
    }

    var name: String {
        profile?.name ?? ""
    }

    var description: String {
        profile?.description ?? ""
    }

    var website: String {
        profile?.website ?? ""
    }

    var websiteTitle: String {
        guard let url = websiteURL, let host = url.host() else { return website }
        let trimmedHost = host.hasPrefix(Constants.wwwPrefix)
            ? String(host.dropFirst(Constants.wwwPrefix.count))
            : host
        let path = url.path(percentEncoded: false)
        return path == "/" ? trimmedHost : trimmedHost + path
    }

    var websiteURL: URL? {
        profile?.websiteURL
    }

    var avatarURL: URL? {
        profile?.avatarURL
    }

    var nftCount: Int {
        profile?.nfts.count ?? 0
    }

    var favoritesCount: Int {
        guard userStore.loadState == .loaded else {
            return profile?.likes.count ?? 0
        }
        return userStore.likedIds.count
    }

    var isSkeletonVisible: Bool {
        isLoading && profile == nil
    }

    var isErrorPresented: Bool {
        get { error != nil }
        set { if !newValue { error = nil } }
    }

    @ObservationIgnored private let profileService: ProfileService
    @ObservationIgnored private let userStore: UserStore
    @ObservationIgnored private var hasLoaded = false

    // MARK: - Init

    init(profileService: ProfileService, userStore: UserStore) {
        self.profileService = profileService
        self.userStore = userStore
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
            userStore.applyProfile(try await profileService.loadProfile())
            hasLoaded = true
        } catch {
            guard !error.isCancellation else { return }
            self.error = error
        }
    }
}

private enum Constants {
    static let wwwPrefix = "www."
}
