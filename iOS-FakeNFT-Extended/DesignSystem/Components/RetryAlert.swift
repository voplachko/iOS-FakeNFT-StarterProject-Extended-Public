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
        retryAlert(
            NSLocalizedString("Error.loadData", comment: ""),
            isPresented: isPresented,
            retry: retry
        )
    }
}
