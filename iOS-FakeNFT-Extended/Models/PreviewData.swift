import Foundation

#if DEBUG
extension Nft {
    static let previews: [Nft] = [
        Nft(
            id: "1",
            name: "Archie",
            images: [URL(string: "https://code.s3.yandex.net/Mobile/iOS/NFT/Pink/Archie/1.png")].compactMap { $0 },
            rating: 3,
            price: 1.78,
            author: "1"
        ),
        Nft(
            id: "2",
            name: "Ruby",
            images: [URL(string: "https://code.s3.yandex.net/Mobile/iOS/NFT/Pink/Ruby/1.png")].compactMap { $0 },
            rating: 5,
            price: 8.81,
            author: "1"
        ),
        Nft(
            id: "3",
            name: "Nacho Cheese Flamin Hot",
            images: [URL(string: "https://code.s3.yandex.net/Mobile/iOS/NFT/Pink/Nacho/1.png")].compactMap { $0 },
            rating: 1,
            price: 0.3,
            author: "1"
        )
    ]
}

extension NftCollection {
    static let previews: [NftCollection] = [
        NftCollection(
            id: "1",
            name: "Peach",
            cover: "https://code.s3.yandex.net/Mobile/iOS/NFT/Обложки_коллекций/Peach.png",
            nfts: ["1", "2", "3"],
            description: "Персиковый — как облака над закатным солнцем в океане. "
                + "В этой коллекции совмещены трогательная нежность и живая игривость сказочных зефирных зверей.",
            author: "John Doe",
            website: "https://practicum.yandex.ru/ios-developer"
        ),
        NftCollection(
            id: "2",
            name: "Blue",
            cover: "https://code.s3.yandex.net/Mobile/iOS/NFT/Обложки_коллекций/Blue.png",
            nfts: ["1", "2"],
            description: "Голубая коллекция.",
            author: "2"
        )
    ]
}

extension Profile {
    static let preview = Profile(
        id: "1",
        name: "Joaquin Phoenix",
        avatar: "https://code.s3.yandex.net/landings-v2-ios-developer/space.PNG",
        description: "Дизайнер из Казани, люблю цифровое искусство и бейглы.",
        website: "https://practicum.yandex.ru/ios-developer",
        nfts: ["1", "2", "3"],
        likes: ["1"]
    )
}

extension Order {
    static let preview = Order(id: "1", nfts: ["1", "2", "3"])
}

extension Currency {
    static let previews: [Currency] = [
        Currency(
            id: "1",
            title: "Bitcoin",
            name: "BTC",
            image: "https://code.s3.yandex.net/Mobile/iOS/Currencies/Bitcoin_(BTC).png"
        ),
        Currency(
            id: "2",
            title: "Dogecoin",
            name: "DOGE",
            image: "https://code.s3.yandex.net/Mobile/iOS/Currencies/Dogecoin_(DOGE).png"
        ),
        Currency(
            id: "3",
            title: "Tether",
            name: "USDT",
            image: "https://code.s3.yandex.net/Mobile/iOS/Currencies/Tether_(USDT).png"
        ),
        Currency(
            id: "4",
            title: "Ethereum",
            name: "ETH",
            image: "https://code.s3.yandex.net/Mobile/iOS/Currencies/Ethereum_(ETH).png"
        )
    ]
}

extension User {
    static let previews: [User] = [
        User(
            id: "1",
            name: "Alex",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1", "2"],
            rating: 51
        ),
        User(
            id: "2",
            name: "Bill",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1", "2", "3"],
            rating: 35
        ),
        User(
            id: "3",
            name: "Alla",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1"],
            rating: 71
        ),
        User(
            id: "4",
            name: "Mads",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1", "2"],
            rating: 61
        ),
        User(
            id: "5",
            name: "Timothée",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1", "2", "3"],
            rating: 45
        ),
        User(
            id: "6",
            name: "Lea",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1"],
            rating: 23
        ),
        User(
            id: "7",
            name: "Eric",
            avatar: "",
            description: "Коллекционер NFT",
            website: "https://practicum.yandex.ru/ios-developer",
            nfts: ["1", "2"],
            rating: 11
        )
    ]
}
#endif
