import Kingfisher
import SwiftUI

struct CurrencyView: View {
    @State private var viewModel: CurrencyViewModel
    @State private var isSuccessCoverPresented = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
            LazyVGrid(columns: Constants.columns(for: dynamicTypeSize), spacing: Constants.gridSpacing) {
                if isSkeletonVisible {
                    ForEach(0..<Constants.skeletonCount, id: \.self) { _ in
                        CurrencySkeletonCell()
                    }
                }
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
        .scrollDisabled(isSkeletonVisible)
        .animation(.easeOut, value: isSkeletonVisible)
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
        .sensoryFeedback(.selection, trigger: viewModel.selectedCurrencyId)
        .onChange(of: viewModel.isSuccessPresented) { _, isPresented in
            guard isPresented else { return }
            withoutAnimation {
                isSuccessCoverPresented = true
            }
        }
        .fullScreenCover(isPresented: $isSuccessCoverPresented) {
            PaymentSuccessView(onBackToCart: finishPayment)
                .presentationBackground(.clear)
        }
        .loadErrorAlert(isPresented: $viewModel.isLoadErrorPresented) {
            await viewModel.load()
        }
        .retryAlert(viewModel.paymentErrorTitle, isPresented: $viewModel.isPaymentErrorPresented) {
            await viewModel.retryPayment()
        }
        .task { await viewModel.loadIfNeeded() }
    }

    private func finishPayment() {
        withoutAnimation {
            isSuccessCoverPresented = false
            viewModel.isSuccessPresented = false
            onPaymentFinished()
        }
    }

    private func withoutAnimation(_ changes: () -> Void) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction, changes)
    }

    private var isSkeletonVisible: Bool {
        viewModel.isLoading && viewModel.currencies.isEmpty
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
                            .downsampled(to: ImageLoading.TargetSize.currencyIcon)
                            .resizable()
                            .scaledToFit()
                    }
                    .frame(width: Constants.iconSize, height: Constants.iconSize)
                    .clipShape(RoundedRectangle(cornerRadius: Constants.iconCornerRadius))

                VStack(alignment: .leading, spacing: 0) {
                    Text(currency.title)
                        .ypFont(.regular13)
                        .foregroundStyle(.ypBlack)
                    Text(currency.name)
                        .ypFont(.regular13)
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
        .accessibilityIdentifier("currency.\(currency.id)")
    }
}

private struct CurrencySkeletonCell: View {
    var body: some View {
        SkeletonBlock()
            .frame(height: Constants.cellHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(NSLocalizedString("Common.loading", comment: "")))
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
                    .ypFont(.regular13)
                    .foregroundStyle(.ypBlack)
                if let url = AppLinks.userAgreement {
                    NavigationLink(value: AppRoute.website(url)) {
                        Text(NSLocalizedString("Currency.agreementLink", comment: ""))
                            .ypFont(.regular13)
                            .foregroundStyle(.ypBlue)
                    }
                }
            }

            Button(action: onPay) {
                ZStack {
                    Text(NSLocalizedString("Currency.pay", comment: ""))
                        .ypFont(.bold17)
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
            .accessibilityIdentifier("currency.pay")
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
    static func columns(for dynamicTypeSize: DynamicTypeSize) -> [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: gridSpacing),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 2
        )
    }
    static let cellHeight: CGFloat = 46
    static let iconSize: CGFloat = 36
    static let iconCornerRadius: CGFloat = 6
    static let selectionBorderWidth: CGFloat = 1
    static let payButtonHeight: CGFloat = 60
    static let disabledOpacity: Double = 0.5
    static let skeletonCount = 8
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
