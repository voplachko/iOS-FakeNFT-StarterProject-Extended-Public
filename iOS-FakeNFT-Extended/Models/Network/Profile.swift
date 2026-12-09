import Foundation

struct Profile: Decodable, Sendable, Identifiable, Hashable {
    let id: String
    let name: String
    let avatar: String
    let description: String
    let website: String
    let nfts: [String]
    let likes: [String]

    var avatarURL: URL? { avatar.apiURL }
    var websiteURL: URL? { website.apiURL }
}

extension Profile {
    private enum CodingKeys: String, CodingKey {
        case id, name, avatar, description, website, nfts, likes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        avatar = try container.decode(String.self, forKey: .avatar)
        description = try container.decode(String.self, forKey: .description)
        website = try container.decode(String.self, forKey: .website)
        nfts = try container.decodeUniqueIds(forKey: .nfts)
        likes = try container.decodeUniqueIds(forKey: .likes)
    }
}
