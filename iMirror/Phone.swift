import Foundation

struct Phone: Codable, Identifiable, Equatable {
    let id: UUID
    let address: String
    var name: String
    var title: String?
    var cable: String?
    var window: String?
    var places: [Double]?
    var knowsStarting: Bool?
    var usedAt: Date?

    var label: String { title ?? name }
}
