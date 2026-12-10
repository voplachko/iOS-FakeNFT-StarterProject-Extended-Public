import SwiftUI

struct LikeButton: View {
    static let defaultSize: CGFloat = 40

    let nftId: String
    var size: CGFloat = LikeButton.defaultSize
    var onUnlike: (() -> Void)?

    @Environment(UserStore.self) private var userStore

    var body: some View {
        let isLiked = userStore.isLiked(nftId)
        Button {
            userStore.toggleLike(nftId)
            if isLiked {
                onUnlike?()
            }
        } label: {
            Image(.ic40Heart)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(isLiked ? Color.ypRed : Color.ypWhiteUniversal)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!userStore.canToggleLike(nftId))
        .sensoryFeedback(.selection, trigger: isLiked)
        .accessibilityLabel(Text(NSLocalizedString(isLiked ? "Nft.unlike" : "Nft.like", comment: "")))
    }
}

#if DEBUG
#Preview {
    let store = UserStore.preview()
    LikeButton(nftId: "1")
        .padding(Spacing.x4)
        .background(.ypGrey)
        .environment(store)
        .task { await store.load() }
}
#endif
