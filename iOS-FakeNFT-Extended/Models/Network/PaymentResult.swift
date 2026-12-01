import Foundation

struct PaymentResult: Decodable, Sendable, Identifiable, Hashable {
    let id: String
    let success: Bool
    let orderId: String
}
