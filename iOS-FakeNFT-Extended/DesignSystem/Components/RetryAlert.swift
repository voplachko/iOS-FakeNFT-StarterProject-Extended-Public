import SwiftUI

extension View {
    func retryAlert(
        _ title: String,
        isPresented: Binding<Bool>,
        retry: @escaping () async -> Void
    ) -> some View {
        alert(Text(title), isPresented: isPresented) {
            Button(NSLocalizedString("Error.cancel", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("Error.repeat", comment: "")) {
                Task { await retry() }
            }
        }
    }

    func loadErrorAlert(
        isPresented: Binding<Bool>,
        retry: @escaping () async -> Void
    ) -> some View {
        modifier(LoadErrorAlertModifier(isPresented: isPresented, retry: retry))
    }
}

// MARK: - Load error

private struct LoadErrorAlertModifier: ViewModifier {
    @Binding var isPresented: Bool
    let retry: () async -> Void

    @Environment(NetworkMonitor.self) private var monitor: NetworkMonitor?
    @State private var needsRetry = false

    func body(content: Content) -> some View {
        content
            .retryAlert(
                NSLocalizedString("Error.loadData", comment: ""),
                isPresented: $isPresented
            ) {
                needsRetry = false
                await retry()
            }
            .onChange(of: isPresented) { _, isPresented in
                if isPresented {
                    needsRetry = true
                }
            }
            .onChange(of: monitor?.reconnectCount) {
                guard needsRetry else { return }
                needsRetry = false
                isPresented = false
                Task { await retry() }
            }
    }
}
