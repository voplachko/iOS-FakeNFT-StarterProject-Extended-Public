import SwiftUI

extension EnvironmentValues {
    @Entry var zoomNamespace: Namespace.ID? = nil
}

extension View {
    func zoomTransitionSource(
        id: some Hashable,
        cornerRadius: CGFloat = Radius.medium
    ) -> some View {
        modifier(ZoomTransitionSourceModifier(id: AnyHashable(id), cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func zoomTransition(
        sourceID: some Hashable,
        in namespace: Namespace.ID
    ) -> some View {
        if #available(iOS 18, *) {
            navigationTransition(.zoom(sourceID: AnyHashable(sourceID), in: namespace))
        } else {
            self
        }
    }
}

private struct ZoomTransitionSourceModifier: ViewModifier {
    let id: AnyHashable
    let cornerRadius: CGFloat

    @Environment(\.zoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18, *), let namespace {
            content.matchedTransitionSource(id: id, in: namespace) { source in
                source.clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            }
        } else {
            content
        }
    }
}
