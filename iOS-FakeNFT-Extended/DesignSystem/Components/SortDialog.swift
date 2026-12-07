import SwiftUI

extension View {
    func sortDialog<Option: SortOption>(
        isPresented: Binding<Bool>,
        selection: Binding<Option>
    ) -> some View {
        actionSheet(
            isPresented: isPresented,
            title: NSLocalizedString("Sort.title", comment: ""),
            actions: Option.allCases.map { option in
                ActionSheetAction(id: option.id, title: option.title) {
                    withAnimation(.snappy(duration: Constants.sortAnimationDuration)) {
                        selection.wrappedValue = option
                    }
                }
            }
        )
    }

    func sortable<Option: SortOption>(
        selection: Binding<Option>,
        isEnabled: Bool = true
    ) -> some View {
        modifier(SortableModifier(selection: selection, isEnabled: isEnabled))
    }
}

struct SortButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(.ic40Sort)
                .renderingMode(.template)
                .foregroundStyle(.ypBlack)
        }
        .accessibilityLabel(Text(NSLocalizedString("Sort.title", comment: "")))
    }
}

private struct SortableModifier<Option: SortOption>: ViewModifier {
    @Binding var selection: Option
    let isEnabled: Bool
    @State private var isPresented = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                if isEnabled {
                    ToolbarItem(placement: .topBarTrailing) {
                        SortButton {
                            isPresented = true
                        }
                    }
                }
            }
            .sortDialog(isPresented: $isPresented, selection: $selection)
            .sensoryFeedback(.selection, trigger: selection)
    }
}

private struct SortPreview: View {
    @AppStorage(CartSortOption.storageKey) private var sort = CartSortOption.defaultValue

    var body: some View {
        NavigationStack {
            Text(sort.title)
                .ypFont(.regular17)
                .sortable(selection: $sort)
        }
    }
}

#Preview {
    SortPreview()
}

private enum Constants {
    static let sortAnimationDuration: TimeInterval = 0.4
}
