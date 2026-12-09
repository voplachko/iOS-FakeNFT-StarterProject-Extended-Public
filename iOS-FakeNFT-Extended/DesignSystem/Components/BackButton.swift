import SwiftUI

struct BackButton: View {
    var size: CGFloat = Constants.defaultSize

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.backward")
                .ypFont(.bold17)
                .foregroundStyle(.ypBlack)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(NSLocalizedString("Common.back", comment: "")))
        .accessibilityIdentifier("nav.back")
    }
}

private enum Constants {
    static let defaultSize: CGFloat = 44
}
