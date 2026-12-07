import Kingfisher
import SwiftUI

struct ProfileEditView: View {
    enum Field: Hashable {
        case name
        case description
        case website
    }

    @State private var viewModel: ProfileEditViewModel
    @FocusState private var focusedField: Field?
    @State private var isPhotoMenuPresented = false
    @State private var isAvatarLinkAlertPresented = false
    @State private var isExitAlertPresented = false
    @Environment(\.dismiss) private var dismiss
    private let onSaved: (Profile) -> Void

    init(
        profile: Profile,
        profileService: ProfileService,
        onSaved: @escaping (Profile) -> Void
    ) {
        _viewModel = State(initialValue: ProfileEditViewModel(
            profile: profile,
            profileService: profileService
        ))
        self.onSaved = onSaved
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.x6) {
                avatar
                    .padding(.bottom, Spacing.x0_5)
                nameField
                descriptionField
                websiteField
            }
            .padding(.horizontal, Spacing.x4)
            .padding(.top, Spacing.x5)
            .padding(.bottom, Spacing.x6)
            .disabled(viewModel.isSaving)
            .contentShape(Rectangle())
            .onTapGesture { focusedField = nil }
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if viewModel.hasChanges {
                saveButton
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: viewModel.hasChanges)
        .scrollDismissesKeyboard(.interactively)
        .background(.ypWhite)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .navigationBarBackButtonHidden(viewModel.hasChanges)
        .swipeBackDisabled(viewModel.hasChanges)
        .toolbar {
            if viewModel.hasChanges {
                ToolbarItem(placement: .topBarLeading) {
                    backButton
                }
            }
        }
        .actionSheet(
            isPresented: $isPhotoMenuPresented,
            title: NSLocalizedString("ProfileEdit.photo", comment: ""),
            actions: photoActions,
            cancelTitle: NSLocalizedString("Error.cancel", comment: "")
        )
        .alert(
            NSLocalizedString("ProfileEdit.photoLink", comment: ""),
            isPresented: $isAvatarLinkAlertPresented
        ) {
            TextField(
                NSLocalizedString("ProfileEdit.photoLinkPlaceholder", comment: ""),
                text: $viewModel.avatarLinkDraft
            )
            .keyboardType(.URL)
            .textContentType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Button(NSLocalizedString("Error.cancel", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("ProfileEdit.save", comment: "")) {
                withAnimation(.snappy) {
                    viewModel.saveAvatarLink()
                }
            }
            .disabled(!viewModel.isAvatarLinkValid)
        }
        .alert(
            NSLocalizedString("ProfileEdit.exitTitle", comment: ""),
            isPresented: $isExitAlertPresented
        ) {
            Button(NSLocalizedString("ProfileEdit.stay", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("ProfileEdit.exit", comment: ""), role: .destructive) {
                dismiss()
            }
        }
        .retryAlert(
            NSLocalizedString("ProfileEdit.saveFailed", comment: ""),
            isPresented: $viewModel.isSaveErrorPresented
        ) {
            await save()
        }
    }

    // MARK: - Actions

    private func save() async {
        focusedField = nil
        guard let profile = await viewModel.save() else { return }
        onSaved(profile)
    }

    private var photoActions: [ActionSheetAction] {
        var actions = [
            ActionSheetAction(
                id: "change",
                title: NSLocalizedString("ProfileEdit.changePhoto", comment: "")
            ) {
                focusedField = nil
                viewModel.beginAvatarLinkEditing()
                isAvatarLinkAlertPresented = true
            }
        ]
        if viewModel.hasAvatar {
            actions.append(ActionSheetAction(
                id: "remove",
                title: NSLocalizedString("ProfileEdit.removePhoto", comment: ""),
                role: .destructive
            ) {
                withAnimation(.snappy) {
                    viewModel.removeAvatar()
                }
            })
        }
        return actions
    }

    // MARK: - Parts

    private var backButton: some View {
        Button {
            focusedField = nil
            isExitAlertPresented = true
        } label: {
            Image(systemName: "chevron.backward")
                .ypFont(.bold17)
                .foregroundStyle(.ypBlack)
        }
        .disabled(viewModel.isSaving)
        .accessibilityLabel(Text(NSLocalizedString("Common.back", comment: "")))
    }

    private var saveButton: some View {
        Button {
            Task { await save() }
        } label: {
            ZStack {
                Text(NSLocalizedString("ProfileEdit.save", comment: ""))
                    .ypFont(.bold17)
                    .foregroundStyle(.ypWhite)
                    .opacity(viewModel.isSaving ? 0 : 1)
                if viewModel.isSaving {
                    ProgressView()
                        .tint(.ypWhite)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Constants.saveButtonHeight)
            .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
            .opacity(viewModel.canSave || viewModel.isSaving ? 1 : Constants.disabledOpacity)
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.canSave)
        .padding(.horizontal, Spacing.x4)
        .padding(.vertical, Spacing.x4)
        .background(.ypWhite)
    }

    private var avatar: some View {
        Button {
            focusedField = nil
            isPhotoMenuPresented = true
        } label: {
            avatarImage
                .frame(width: Constants.avatarSize, height: Constants.avatarSize)
                .clipShape(Circle())
                .overlay(alignment: .bottomTrailing) {
                    CameraBadge()
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityLabel(Text(NSLocalizedString("ProfileEdit.photo", comment: "")))
        .accessibilityHint(Text(NSLocalizedString("ProfileEdit.photoHint", comment: "")))
    }

    @ViewBuilder
    private var avatarImage: some View {
        if let url = viewModel.avatarURL {
            KFImage(url)
                .downsampled(to: ImageLoading.TargetSize.avatar)
                .placeholder { AvatarPlaceholder() }
                .resizable()
                .scaledToFill()
                .id(url)
                .transition(.opacity)
        } else {
            AvatarPlaceholder()
                .transition(.opacity)
        }
    }

    private var nameField: some View {
        ProfileEditField(
            title: NSLocalizedString("ProfileEdit.name", comment: ""),
            text: $viewModel.name,
            isFocused: focusedField == .name
        )
        .focused($focusedField, equals: .name)
        .textContentType(.name)
        .submitLabel(.next)
        .onSubmit { focusedField = .description }
    }

    private var descriptionField: some View {
        ProfileEditField(
            title: NSLocalizedString("ProfileEdit.description", comment: ""),
            text: $viewModel.description,
            isFocused: focusedField == .description,
            isMultiline: true
        )
        .focused($focusedField, equals: .description)
    }

    private var websiteField: some View {
        ProfileEditField(
            title: NSLocalizedString("ProfileEdit.website", comment: ""),
            text: $viewModel.website,
            isFocused: focusedField == .website
        )
        .focused($focusedField, equals: .website)
        .textContentType(.URL)
        .keyboardType(.URL)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .submitLabel(.done)
        .onSubmit { focusedField = nil }
    }
}

// MARK: - Field

private struct ProfileEditField: View {
    let title: String
    @Binding var text: String
    let isFocused: Bool
    var isMultiline = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x2) {
            Text(title)
                .ypFont(.bold22)
                .foregroundStyle(.ypBlack)
                .accessibilityHidden(true)

            HStack(alignment: .center, spacing: Spacing.x2) {
                TextField(
                    "",
                    text: $text,
                    axis: isMultiline ? .vertical : .horizontal
                )
                .ypFont(.regular17)
                .foregroundStyle(.ypBlack)
                .tint(.ypBlue)
                .accessibilityLabel(Text(title))

                if isFocused && !isMultiline && !text.isEmpty {
                    clearButton
                }
            }
            .padding(.horizontal, Spacing.x4)
            .padding(.vertical, Constants.fieldVerticalPadding)
            .frame(minHeight: Constants.fieldMinHeight)
            .background(.ypLightGrey, in: RoundedRectangle(cornerRadius: Radius.medium))
            .animation(.snappy, value: text.isEmpty)
        }
    }

    private var clearButton: some View {
        Button {
            text = ""
        } label: {
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.ypGrey)
        }
        .buttonStyle(.plain)
        .transition(.opacity)
        .accessibilityLabel(Text(NSLocalizedString("Common.clear", comment: "")))
    }
}

// MARK: - Avatar

private struct AvatarPlaceholder: View {
    var body: some View {
        Image(systemName: "person.crop.circle.fill")
            .resizable()
            .foregroundStyle(.ypGrey)
    }
}

// MARK: - Camera badge

private struct CameraBadge: View {
    var body: some View {
        Image(systemName: "camera.fill")
            .font(.system(size: Constants.cameraIconSize))
            .foregroundStyle(.ypBlack)
            .frame(width: Constants.cameraBadgeSize, height: Constants.cameraBadgeSize)
            .background(.ypLightGrey, in: Circle())
            .overlay {
                Circle()
                    .strokeBorder(Color.ypWhite, lineWidth: Constants.cameraBadgeBorder)
            }
    }
}

private enum Constants {
    static let avatarSize: CGFloat = 70
    static let cameraBadgeSize: CGFloat = 23
    static let cameraIconSize: CGFloat = 10
    static let cameraBadgeBorder: CGFloat = 1
    static let fieldMinHeight: CGFloat = 44
    static let fieldVerticalPadding: CGFloat = 11
    static let saveButtonHeight: CGFloat = 60
    static let disabledOpacity: Double = 0.5
}

#if DEBUG
#Preview {
    NavigationStack {
        ProfileEditView(profile: .preview, profileService: ProfileServiceMock()) { _ in }
    }
}
#endif
