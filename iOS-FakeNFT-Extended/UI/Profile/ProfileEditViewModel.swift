import Foundation
import Observation

@MainActor
@Observable
final class ProfileEditViewModel {
    // MARK: - State

    var name: String
    var description: String
    var website: String
    private(set) var avatar: String
    private(set) var isSaving = false
    var avatarLinkDraft = ""
    var saveError: Error?

    var avatarURL: URL? {
        avatar.apiURL
    }

    var canSave: Bool {
        hasChanges && !isSaving && !name.trimmed.isEmpty
    }

    var isSaveErrorPresented: Bool {
        get { saveError != nil }
        set { if !newValue { saveError = nil } }
    }

    var hasAvatar: Bool {
        !avatar.trimmed.isEmpty
    }

    var isAvatarLinkValid: Bool {
        guard
            let url = avatarLinkDraft.apiURL,
            let scheme = url.scheme?.lowercased(),
            Constants.allowedSchemes.contains(scheme),
            url.host()?.isEmpty == false
        else { return false }
        return true
    }

    var hasChanges: Bool {
        name.trimmed != original.name.trimmed
            || description.trimmed != original.description.trimmed
            || website.trimmed != original.website.trimmed
            || avatar != original.avatar
    }

    @ObservationIgnored private let original: Profile
    @ObservationIgnored private let profileService: ProfileService

    // MARK: - Init

    init(profile: Profile, profileService: ProfileService) {
        original = profile
        self.profileService = profileService
        name = profile.name
        description = profile.description
        website = profile.website
        avatar = profile.avatar
    }

    // MARK: - Saving

    func save() async -> Profile? {
        guard canSave else { return nil }
        isSaving = true
        saveError = nil
        defer { isSaving = false }

        do {
            return try await profileService.updateProfile(
                name: changed(name, from: original.name),
                description: changed(description, from: original.description),
                website: changed(website, from: original.website),
                avatar: changed(avatar, from: original.avatar)
            )
        } catch {
            if !error.isCancellation {
                saveError = error
            }
            return nil
        }
    }

    // MARK: - Avatar

    func beginAvatarLinkEditing() {
        avatarLinkDraft = avatar
    }

    func saveAvatarLink() {
        guard isAvatarLinkValid else { return }
        avatar = avatarLinkDraft.trimmed
    }

    func removeAvatar() {
        avatar = ""
    }

    // MARK: - Private

    private func changed(_ value: String, from originalValue: String) -> String? {
        let trimmedValue = value.trimmed
        return trimmedValue == originalValue.trimmed ? nil : trimmedValue
    }
}

private enum Constants {
    static let allowedSchemes: Set<String> = ["http", "https"]
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
