import Foundation

extension Double {
    func ethFormatted(locale: Locale = .current) -> String {
        formatted(
            .currency(code: "ETH")
                .precision(.fractionLength(2))
                .locale(locale)
        )
    }
}
