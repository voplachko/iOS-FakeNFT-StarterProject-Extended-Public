import Kingfisher
import SwiftUI

extension View {
    func cartDeleteConfirmation(
        item: Binding<Nft?>,
        onDelete: @escaping (Nft) -> Void
    ) -> some View {
        modifier(CartDeleteConfirmationModifier(item: item, onDelete: onDelete))
    }
}

// MARK: - Modifier

private struct CartDeleteConfirmationModifier: ViewModifier {
    @Binding var item: Nft?
    let onDelete: (Nft) -> Void

    @State private var presentedNft: Nft?

    func body(content: Content) -> some View {
        content
            .onChange(of: item) { _, newValue in
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    presentedNft = newValue
                }
            }
            .fullScreenCover(item: $presentedNft) { nft in
                CartDeleteConfirmationView(
                    nft: nft,
                    onDelete: { onDelete(nft) },
                    onClose: { item = nil }
                )
                .presentationBackground(.clear)
            }
    }
}

// MARK: - View

private struct CartDeleteConfirmationView: View {
    let nft: Nft
    let onDelete: () -> Void
    let onClose: () -> Void

    @State private var isShown = false

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: Spacing.x5) {
                VStack(spacing: Spacing.x3) {
                    image
                    Text(NSLocalizedString("Cart.deleteConfirmation", comment: ""))
                        .ypFont(.regular13)
                        .foregroundStyle(.ypBlack)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: Constants.textWidth)
                }
                HStack(spacing: Spacing.x2) {
                    button(
                        title: NSLocalizedString("Cart.delete", comment: ""),
                        color: .ypRed,
                        action: delete
                    )
                    button(
                        title: NSLocalizedString("Cart.back", comment: ""),
                        color: .ypWhite,
                        action: close
                    )
                }
            }
            .scaleEffect(isShown ? 1 : Constants.hiddenScale)
        }
        .opacity(isShown ? 1 : 0)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
        .onAppear {
            withAnimation(.easeOut(duration: Constants.animationDuration)) {
                isShown = true
            }
        }
    }

    private var image: some View {
        Color.ypLightGrey
            .overlay {
                KFImage(nft.images.first)
                    .downsampled(to: ImageLoading.TargetSize.nftRow)
                    .placeholder { SkeletonBlock(cornerRadius: 0) }
                    .resizable()
                    .scaledToFill()
            }
            .frame(width: Constants.imageSize, height: Constants.imageSize)
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium))
            .accessibilityHidden(true)
    }

    private func button(
        title: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .ypFont(.regular17)
                .foregroundStyle(color)
                .frame(width: Constants.buttonWidth, height: Constants.buttonHeight)
                .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.medium))
        }
        .buttonStyle(.plain)
    }

    private func delete() {
        onDelete()
        close()
    }

    private func close() {
        withAnimation(.easeIn(duration: Constants.animationDuration)) {
            isShown = false
        } completion: {
            onClose()
        }
    }
}

private enum Constants {
    static let imageSize: CGFloat = 108
    static let textWidth: CGFloat = 180
    static let buttonWidth: CGFloat = 127
    static let buttonHeight: CGFloat = 44
    static let hiddenScale: CGFloat = 0.9
    static let animationDuration: TimeInterval = 0.2
}

#if DEBUG
#Preview {
    @Previewable @State var item: Nft?
    Button("Удалить") { item = Nft.previews[0] }
        .cartDeleteConfirmation(item: $item) { _ in }
}
#endif
