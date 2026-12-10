import Foundation

struct Nft: Decodable, Sendable, Identifiable, Hashable {
    let id: String
    let name: String
    let images: [URL]
    let rating: Int
    let price: Double
    let author: String
}

extension Nft {
    var authorName: String {
        guard
            let host = author.apiURL?.host(),
            let label = host.split(separator: ".").first
        else { return author }
        return label
            .split(whereSeparator: { $0 == "_" || $0 == "-" })
            .map { $0.capitalized }
            .joined(separator: " ")
    }
}
