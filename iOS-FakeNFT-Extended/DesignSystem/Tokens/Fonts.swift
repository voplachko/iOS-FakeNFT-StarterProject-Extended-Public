import SwiftUI
import UIKit

enum YPFont {
    case bold34
    case bold32
    case bold22
    case bold17
    case regular17
    case regular15
    case regular13
    case medium10

    var size: CGFloat {
        switch self {
        case .bold34: 34
        case .bold32: 32
        case .bold22: 22
        case .bold17, .regular17: 17
        case .regular15: 15
        case .regular13: 13
        case .medium10: 10
        }
    }

    var weight: Font.Weight {
        switch self {
        case .bold34, .bold32, .bold22, .bold17: .bold
        case .regular17, .regular15, .regular13: .regular
        case .medium10: .medium
        }
    }

    var textStyle: Font.TextStyle {
        switch self {
        case .bold34, .bold32: .largeTitle
        case .bold22: .title2
        case .bold17: .headline
        case .regular17: .body
        case .regular15: .subheadline
        case .regular13: .footnote
        case .medium10: .caption2
        }
    }
}

// MARK: - SwiftUI

extension View {
    func ypFont(_ font: YPFont) -> some View {
        modifier(ScaledFontModifier(font: font))
    }
}

private struct ScaledFontModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight

    init(font: YPFont) {
        _size = ScaledMetric(wrappedValue: font.size, relativeTo: font.textStyle)
        weight = font.weight
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight))
    }
}

// MARK: - UIKit

extension UIFont {
    static let ypMedium10 = UIFont.systemFont(ofSize: YPFont.medium10.size, weight: .medium)
}
