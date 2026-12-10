import SwiftUI
import UIKit

extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}

// MARK: - Blocking

extension View {
    func swipeBackDisabled(_ isDisabled: Bool) -> some View {
        background(
            SwipeBackBlocker(isBlocked: isDisabled)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        )
    }
}

private struct SwipeBackBlocker: UIViewControllerRepresentable {
    let isBlocked: Bool

    func makeUIViewController(context: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.isBlocked = isBlocked
    }

    final class Controller: UIViewController {
        var isBlocked = false {
            didSet { applyGestures(enabled: !isBlocked) }
        }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            applyGestures(enabled: !isBlocked)
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            applyGestures(enabled: true)
        }

        private func applyGestures(enabled: Bool) {
            guard let navigationController else { return }
            navigationController.interactivePopGestureRecognizer?.isEnabled = enabled
            if #available(iOS 26, *) {
                navigationController.interactiveContentPopGestureRecognizer?.isEnabled = enabled
            }
        }
    }
}
