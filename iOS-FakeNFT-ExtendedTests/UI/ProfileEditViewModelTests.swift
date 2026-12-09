import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class ProfileEditViewModelTests: XCTestCase {
    private let profile = Profile(
        id: "1",
        name: "Joaquin Phoenix",
        avatar: "https://example.com/avatar.png",
        description: "Дизайнер из Казани",
        website: "https://example.com",
        nfts: [],
        likes: []
    )

    func testFieldsAreFilledFromProfile() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))

        XCTAssertEqual(viewModel.name, "Joaquin Phoenix")
        XCTAssertEqual(viewModel.description, "Дизайнер из Казани")
        XCTAssertEqual(viewModel.website, "https://example.com")
        XCTAssertEqual(viewModel.avatarURL, URL(string: "https://example.com/avatar.png"))
        XCTAssertFalse(viewModel.hasChanges)
    }

    func testEditingFieldMarksChanges() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))

        viewModel.description = "Новое описание"

        XCTAssertTrue(viewModel.hasChanges)
    }

    func testWhitespaceOnlyEditIsNotAChange() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))

        viewModel.name = "Joaquin Phoenix  "
        viewModel.website = " https://example.com"

        XCTAssertFalse(viewModel.hasChanges)
    }

    func testRestoringOriginalValueClearsChanges() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))

        viewModel.name = "Joaquin"
        viewModel.name = "Joaquin Phoenix"

        XCTAssertFalse(viewModel.hasChanges)
    }

    func testSavingAvatarLinkShowsNewAvatar() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))
        viewModel.beginAvatarLinkEditing()
        XCTAssertEqual(
            viewModel.avatarLinkDraft,
            "https://example.com/avatar.png",
            "Поле заполнено текущей ссылкой"
        )

        viewModel.avatarLinkDraft = " https://example.com/new.png "
        viewModel.saveAvatarLink()

        XCTAssertEqual(viewModel.avatarURL, URL(string: "https://example.com/new.png"))
        XCTAssertTrue(viewModel.hasChanges)
    }

    func testInvalidAvatarLinkIsNotSaved() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))

        for link in ["", "   ", "avatar.png", "ftp://example.com/a.png", "https://"] {
            viewModel.avatarLinkDraft = link
            XCTAssertFalse(viewModel.isAvatarLinkValid, link)
            viewModel.saveAvatarLink()
        }

        XCTAssertEqual(viewModel.avatarURL, URL(string: "https://example.com/avatar.png"))
        XCTAssertFalse(viewModel.hasChanges)
    }

    func testRemovingAvatarShowsPlaceholder() {
        let viewModel = ProfileEditViewModel(profile: profile, profileService: ProfileServiceStub(profile: profile))

        viewModel.removeAvatar()

        XCTAssertNil(viewModel.avatarURL)
        XCTAssertFalse(viewModel.hasAvatar)
        XCTAssertTrue(viewModel.hasChanges)
    }

    // MARK: - Saving

    func testSendsOnlyChangedFieldsAndReturnsSavedProfile() async {
        let service = ProfileServiceStub(profile: profile)
        let viewModel = ProfileEditViewModel(profile: profile, profileService: service)
        viewModel.description = "  Новое описание "
        viewModel.removeAvatar()

        let saved = await viewModel.save()

        let calls = await service.sentUpdates
        XCTAssertEqual(calls, [ProfileUpdateCall(
            name: nil,
            description: "Новое описание",
            website: nil,
            avatar: ""
        )])
        XCTAssertEqual(saved?.description, "Новое описание")
        XCTAssertEqual(saved?.name, "Joaquin Phoenix")
        XCTAssertFalse(viewModel.isSaving)
    }

    func testCannotSaveWithoutChangesOrWithEmptyName() async {
        let service = ProfileServiceStub(profile: profile)
        let viewModel = ProfileEditViewModel(profile: profile, profileService: service)
        XCTAssertFalse(viewModel.canSave)

        viewModel.name = "   "
        XCTAssertTrue(viewModel.hasChanges)
        XCTAssertFalse(viewModel.canSave)

        let saved = await viewModel.save()

        XCTAssertNil(saved)
        let calls = await service.sentUpdates
        XCTAssertTrue(calls.isEmpty)
    }

    func testSaveErrorIsShownAndChangesKept() async {
        let service = ProfileServiceStub(profile: profile)
        await service.setShouldFailSaving(true)
        let viewModel = ProfileEditViewModel(profile: profile, profileService: service)
        viewModel.name = "Joaquin"

        let saved = await viewModel.save()

        XCTAssertNil(saved)
        XCTAssertTrue(viewModel.isSaveErrorPresented)
        XCTAssertEqual(viewModel.name, "Joaquin")
        XCTAssertTrue(viewModel.canSave, "Можно повторить")
    }

    func testSavedProfileIsVisibleOnProfileScreen() async {
        let service = ProfileServiceStub(profile: profile)
        let store = UserStore(profileService: service, orderService: OrderServiceStub())
        await store.load()
        let profileViewModel = ProfileViewModel(profileService: service, userStore: store)
        let editViewModel = ProfileEditViewModel(profile: profile, profileService: service)
        editViewModel.name = "Хоакин"

        if let saved = await editViewModel.save() {
            store.applyProfile(saved)
        }

        XCTAssertEqual(profileViewModel.name, "Хоакин")
    }
}
