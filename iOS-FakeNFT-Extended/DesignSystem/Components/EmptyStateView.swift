import SwiftUI

struct EmptyStateView: View {
    let symbol: String
    let title: String
    let message: String

    @Environment(TabNavigator.self) private var navigator: TabNavigator?
    @State private var bounce = false

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: symbol)
                .font(.system(size: Constants.symbolSize, weight: .regular))
                .foregroundStyle(.ypBlack)
                .symbolEffect(.bounce, options: .nonRepeating, value: bounce)
                .frame(width: Constants.circleSize, height: Constants.circleSize)
                .background(.ypLightGrey, in: Circle())
                .accessibilityHidden(true)

            Text(title)
                .ypFont(.bold17)
                .foregroundStyle(.ypBlack)
                .multilineTextAlignment(.center)
                .padding(.top, Spacing.x6)

            Text(message)
                .ypFont(.regular15)
                .foregroundStyle(.ypGrey)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.x2)

            if let navigator {
                Button {
                    navigator.openCatalog()
                } label: {
                    Text(NSLocalizedString("EmptyState.toCatalog", comment: ""))
                        .ypFont(.bold17)
                        .foregroundStyle(.ypWhite)
                        .padding(.horizontal, Spacing.x8)
                        .frame(minHeight: Constants.buttonHeight)
                        .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
                }
                .buttonStyle(.plain)
                .padding(.top, Spacing.x6)
            }
        }
        .padding(.horizontal, Spacing.x8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("emptyState")
        .onAppear { bounce.toggle() }
    }
}

private enum Constants {
    static let circleSize: CGFloat = 88
    static let symbolSize: CGFloat = 34
    static let buttonHeight: CGFloat = 44
}

#Preview {
    EmptyStateView(
        symbol: "cart",
        title: "Корзина пуста",
        message: "Добавляйте NFT из каталога — они появятся здесь"
    )
    .environment(TabNavigator())
}
