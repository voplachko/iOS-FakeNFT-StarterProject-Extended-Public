import Foundation

struct Currency: Decodable, Sendable, Identifiable, Hashable {
    let id: String
    let title: String
    let name: String
    let image: String

    var imageURL: URL? { image.apiURL }
}
