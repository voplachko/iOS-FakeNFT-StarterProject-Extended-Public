import SwiftUI

struct BackButton: View {
    var size: CGFloat = Constants.defaultSize

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.backward")
                .font(.ypBold17)
                .foregroundStyle(.ypBlack)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(NSLocalizedString("Common.back", comment: "")))
    }
}

private enum Constants {
    static let defaultSize: CGFloat = 44
}
