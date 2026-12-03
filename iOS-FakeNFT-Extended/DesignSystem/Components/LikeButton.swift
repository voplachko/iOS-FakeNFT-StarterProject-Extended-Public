import SwiftUI

struct LikeButton: View {
    let nftId: String

    @Environment(UserStore.self) private var userStore

    var body: some View {
        let isLiked = userStore.isLiked(nftId)
        Button {
            userStore.toggleLike(nftId)
        } label: {
            Image(.ic40Heart)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(isLiked ? Color.ypRed : Color.ypWhiteUniversal)
                .frame(width: Constants.size, height: Constants.size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!userStore.canToggleLike(nftId))
        .sensoryFeedback(.selection, trigger: isLiked)
        .accessibilityLabel(Text(NSLocalizedString(isLiked ? "Nft.unlike" : "Nft.like", comment: "")))
    }
}

private enum Constants {
    static let size: CGFloat = 40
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
