import Foundation

enum NftSlot: Identifiable, Hashable, Sendable {
    case loading(id: String)
    case loaded(Nft)

    var id: String {
        switch self {
        case .loading(let id): id
        case .loaded(let nft): nft.id
        }
    }

    var nft: Nft? {
        if case .loaded(let nft) = self { nft } else { nil }
    }

    static func placeholders(for ids: [String], keeping loaded: [NftSlot] = []) -> [NftSlot] {
        let loadedById = Dictionary(
            loaded.compactMap { $0.nft }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        return ids.map { id in
            loadedById[id].map(NftSlot.loaded) ?? .loading(id: id)
        }
    }
}
