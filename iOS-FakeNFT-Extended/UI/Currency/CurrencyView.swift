import Kingfisher
import SwiftUI

struct CurrencyView: View {
    @State private var viewModel: CurrencyViewModel
    private let onPaymentFinished: () -> Void

    init(
        currencyService: CurrencyService,
        userStore: UserStore,
        onPaymentFinished: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: CurrencyViewModel(
            currencyService: currencyService,
            userStore: userStore
        ))
        self.onPaymentFinished = onPaymentFinished
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Constants.columns, spacing: Constants.gridSpacing) {
                ForEach(viewModel.currencies) { currency in
                    CurrencyCell(
                        currency: currency,
                        isSelected: viewModel.isSelected(currency)
                    ) {
                        viewModel.select(currency)
                    }
                }
            }
            .padding(.horizontal, Spacing.x4)
            .padding(.top, Spacing.x5)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PaymentBar(
                canPay: viewModel.canPay,
                isPaying: viewModel.isPaying,
                onPay: { Task { await viewModel.pay() } }
            )
        }
        .background(.ypWhite)
        .navigationTitle(NSLocalizedString("Currency.title", comment: ""))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .toolbar(.hidden, for: .tabBar)
        .loadingOverlay(viewModel.isLoading && viewModel.currencies.isEmpty)
        .sensoryFeedback(.selection, trigger: viewModel.selectedCurrencyId)
        .fullScreenCover(isPresented: $viewModel.isSuccessPresented, onDismiss: onPaymentFinished) {
            PaymentSuccessView {
                viewModel.isSuccessPresented = false
            }
        }
        .alert(
            Text(NSLocalizedString("Error.loadData", comment: "")),
            isPresented: $viewModel.isLoadErrorPresented
        ) {
            Button(NSLocalizedString("Error.cancel", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("Error.repeat", comment: "")) {
                Task { await viewModel.load() }
            }
        }
        .alert(
            Text(NSLocalizedString("Payment.failed", comment: "")),
            isPresented: $viewModel.isPaymentErrorPresented
        ) {
            Button(NSLocalizedString("Error.cancel", comment: ""), role: .cancel) {}
            Button(NSLocalizedString("Error.repeat", comment: "")) {
                Task { await viewModel.pay() }
            }
        }
        .task { await viewModel.loadIfNeeded() }
    }
}

// MARK: - Cell

private struct CurrencyCell: View {
    let currency: Currency
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Spacing.x1) {
                Color.ypBlackUniversal
                    .overlay {
                        KFImage(currency.imageURL)
                            .resizable()
                            .scaledToFit()
                    }
                    .frame(width: Constants.iconSize, height: Constants.iconSize)
                    .clipShape(RoundedRectangle(cornerRadius: Constants.iconCornerRadius))

                VStack(alignment: .leading, spacing: 0) {
                    Text(currency.title)
                        .font(.ypRegular13)
                        .foregroundStyle(.ypBlack)
                    Text(currency.name)
                        .font(.ypRegular13)
                        .foregroundStyle(.ypGreen)
                }
                .lineLimit(1)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.x3)
            .padding(.vertical, Spacing.x1)
            .frame(minHeight: Constants.cellHeight)
            .background(.ypLightGrey, in: RoundedRectangle(cornerRadius: Radius.medium))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.medium)
                    .strokeBorder(Color.ypBlack, lineWidth: isSelected ? Constants.selectionBorderWidth : 0)
            }
            .contentShape(RoundedRectangle(cornerRadius: Radius.medium))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(currency.title), \(currency.name)"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - Payment bar

private struct PaymentBar: View {
    let canPay: Bool
    let isPaying: Bool
    let onPay: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.x4) {
            VStack(alignment: .leading, spacing: 0) {
                Text(NSLocalizedString("Currency.agreementPrefix", comment: ""))
                    .font(.ypRegular13)
                    .foregroundStyle(.ypBlack)
                if let url = AppLinks.userAgreement {
                    NavigationLink {
                        WebScreen(url: url)
                    } label: {
                        Text(NSLocalizedString("Currency.agreementLink", comment: ""))
                            .font(.ypRegular13)
                            .foregroundStyle(.ypBlue)
                    }
                }
            }

            Button(action: onPay) {
                ZStack {
                    Text(NSLocalizedString("Currency.pay", comment: ""))
                        .font(.ypBold17)
                        .foregroundStyle(.ypWhite)
                        .opacity(isPaying ? 0 : 1)
                    if isPaying {
                        ProgressView()
                            .tint(.ypWhite)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: Constants.payButtonHeight)
                .background(.ypBlack, in: RoundedRectangle(cornerRadius: Radius.large))
                .opacity(canPay || isPaying ? 1 : Constants.disabledOpacity)
            }
            .buttonStyle(.plain)
            .disabled(!canPay)
        }
        .padding(Spacing.x4)
        .background(
            .ypLightGrey,
            in: UnevenRoundedRectangle(
                topLeadingRadius: Radius.medium,
                topTrailingRadius: Radius.medium
            )
        )
    }
}

private enum Constants {
    static let gridSpacing: CGFloat = 7
    static let columns = Array(
        repeating: GridItem(.flexible(), spacing: gridSpacing),
        count: 2
    )
    static let cellHeight: CGFloat = 46
    static let iconSize: CGFloat = 36
    static let iconCornerRadius: CGFloat = 6
    static let selectionBorderWidth: CGFloat = 1
    static let payButtonHeight: CGFloat = 60
    static let disabledOpacity: Double = 0.5
}

#if DEBUG
#Preview {
    let store = UserStore.preview()
    NavigationStack {
        CurrencyView(
            currencyService: CurrencyServiceMock(delay: .seconds(1)),
            userStore: store,
            onPaymentFinished: {}
        )
    }
    .environment(store)
    .task { await store.load() }
}
#endif
