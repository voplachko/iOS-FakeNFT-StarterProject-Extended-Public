import Foundation
import SwiftUI

extension String {
    func matches(_ query: String) -> Bool {
        query.isEmpty || range(of: query, options: SearchMatching.options) != nil
    }
}

enum SearchMatching {
    static let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    static func highlighted(
        _ text: String,
        query: String,
        color: Color
    ) -> AttributedString {
        var result = AttributedString(text)
        guard !query.isEmpty else { return result }
        var searchRange = text.startIndex..<text.endIndex
        while let match = text.range(of: query, options: options, range: searchRange) {
            if let lower = AttributedString.Index(match.lowerBound, within: result),
               let upper = AttributedString.Index(match.upperBound, within: result) {
                result[lower..<upper].foregroundColor = color
            }
            searchRange = match.upperBound..<text.endIndex
        }
        return result
    }
}
