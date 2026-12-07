import Foundation

extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

extension KeyedDecodingContainer {
    func decodeUniqueIds(forKey key: Key) throws -> [String] {
        try (decodeIfPresent([String].self, forKey: key) ?? []).uniqued()
    }
}
