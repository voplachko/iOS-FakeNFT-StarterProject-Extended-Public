import SwiftUI

struct FullScreenLoader: View {
    var body: some View {
        ProgressView()
            .controlSize(.large)
            .tint(.ypBlack)
            .frame(width: Constants.boxSize, height: Constants.boxSize)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: Radius.large))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}

private enum Constants {
    static let boxSize: CGFloat = 82
}

private struct LoadingOverlayModifier: ViewModifier {
    let isLoading: Bool

    func body(content: Content) -> some View {
        content
            .allowsHitTesting(!isLoading)
            .overlay {
                if isLoading {
                    FullScreenLoader()
                }
            }
    }
}

extension View {
    func loadingOverlay(_ isLoading: Bool) -> some View {
        modifier(LoadingOverlayModifier(isLoading: isLoading))
    }
}

#Preview {
    List(1...20, id: \.self) { index in
        Text("Строка \(index)")
            .ypFont(.regular17)
    }
    .loadingOverlay(true)
}
