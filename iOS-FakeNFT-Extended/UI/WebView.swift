import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    let url: URL
    let reloadToken: Int
    @Binding var progress: Double
    @Binding var isLoading: Bool
    @Binding var error: Error?

    func makeCoordinator() -> Coordinator {
        Coordinator(
            progress: $progress,
            isLoading: $isLoading,
            error: $error
        )
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = context.coordinator
        context.coordinator.observe(webView)
        context.coordinator.reloadToken = reloadToken
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let coordinator = context.coordinator
        coordinator.progress = $progress
        coordinator.isLoading = $isLoading
        coordinator.error = $error
        guard coordinator.reloadToken != reloadToken else { return }
        coordinator.reloadToken = reloadToken
        webView.load(URLRequest(url: webView.url ?? url))
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.stopLoading()
        coordinator.stopObserving()
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        var progress: Binding<Double>
        var isLoading: Binding<Bool>
        var error: Binding<Error?>
        var reloadToken = 0
        private var observations: [NSKeyValueObservation] = []

        init(
            progress: Binding<Double>,
            isLoading: Binding<Bool>,
            error: Binding<Error?>
        ) {
            self.progress = progress
            self.isLoading = isLoading
            self.error = error
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation?,
            withError error: Error
        ) {
            report(error)
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation?,
            withError error: Error
        ) {
            report(error)
        }

        private func report(_ error: Error) {
            let nsError = error as NSError
            guard !(nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled) else { return }
            self.error.wrappedValue = error
        }

        func observe(_ webView: WKWebView) {
            observations = [
                webView.observe(\.estimatedProgress, options: [.initial, .new]) { [weak self] webView, _ in
                    MainActor.assumeIsolated {
                        self?.progress.wrappedValue = webView.estimatedProgress
                    }
                },
                webView.observe(\.isLoading, options: [.initial, .new]) { [weak self] webView, _ in
                    MainActor.assumeIsolated {
                        self?.isLoading.wrappedValue = webView.isLoading
                    }
                }
            ]
        }

        func stopObserving() {
            observations.forEach { $0.invalidate() }
            observations.removeAll()
        }
    }
}

struct WebScreen: View {
    let url: URL

    @State private var progress: Double = 0
    @State private var isLoading = true
    @State private var error: Error?
    @State private var reloadToken = 0

    var body: some View {
        WebView(
            url: url,
            reloadToken: reloadToken,
            progress: $progress,
            isLoading: $isLoading,
            error: $error
        )
        .ignoresSafeArea(edges: .bottom)
        .overlay(alignment: .top) {
            if isLoading {
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
                    .tint(.ypBlue)
                    .accessibilityLabel(Text(NSLocalizedString("Web.loading", comment: "")))
            }
        }
        .background(.ypWhite)
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .loadErrorAlert(isPresented: isErrorPresented) {
            reloadToken += 1
        }
    }

    private var isErrorPresented: Binding<Bool> {
        Binding {
            error != nil
        } set: { isPresented in
            if !isPresented {
                error = nil
            }
        }
    }
}

enum AppLinks {
    static let userAgreement = URL(string: "https://yandex.ru/legal/practicum_termsofuse")
}

#Preview {
    NavigationStack {
        if let url = AppLinks.userAgreement {
            WebScreen(url: url)
        }
    }
}
