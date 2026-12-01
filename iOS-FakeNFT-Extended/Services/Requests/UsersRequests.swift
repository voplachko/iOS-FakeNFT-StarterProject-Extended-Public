import Foundation

struct SortQuery: Sendable, Equatable {
    enum Direction: String, Sendable {
        case ascending = "asc"
        case descending = "desc"
    }

    let field: String
    let direction: Direction

    var value: String {
        "\(field),\(direction.rawValue)"
    }
}

struct UsersRequest: NetworkRequest {
    let page: Int
    let size: Int
    let sortBy: SortQuery?

    var endpoint: URL? {
        var components = URLComponents(string: "\(RequestConstants.baseURL)/api/v1/users")
        var queryItems = [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "size", value: String(size))
        ]
        if let sortBy {
            queryItems.append(URLQueryItem(name: "sortBy", value: sortBy.value))
        }
        components?.queryItems = queryItems
        return components?.url
    }
}

struct UserRequest: NetworkRequest {
    let id: String

    var endpoint: URL? {
        URL(string: "\(RequestConstants.baseURL)/api/v1/users/\(id)")
    }
}
