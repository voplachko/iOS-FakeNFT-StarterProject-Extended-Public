import Foundation

struct NftCollection: Decodable, Sendable, Identifiable, Hashable {
    let id: String
    let name: String
    let cover: String
    let nfts: [String]
    let description: String
    let author: String
    var website: String?

    var coverURL: URL? { cover.apiURL }
    var websiteURL: URL? { website?.apiURL }
}

extension NftCollection {
    private enum CodingKeys: String, CodingKey {
        case id, name, cover, nfts, description, author, website
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        cover = try container.decode(String.self, forKey: .cover)
        nfts = try container.decodeUniqueIds(forKey: .nfts)
        description = try container.decode(String.self, forKey: .description)
        author = try container.decode(String.self, forKey: .author)
        website = try container.decodeIfPresent(String.self, forKey: .website)
    }
}
