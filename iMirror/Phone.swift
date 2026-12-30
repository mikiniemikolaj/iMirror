import Foundation

struct Phone: Codable, Identifiable, Equatable {
    let id: UUID
    let address: String
    var name: String
    var title: String?
    var cable: String?
    var window: String?
    var places: [Double]?
    var seen: String?
    var isSeenExactly: Bool?
    var picked: String?
    var knowsStarting: Bool?
    var usedAt: Date?

    var label: String { title ?? name }
    var model: PhoneModel { pickedModel ?? seenModel ?? .standard }
    var pickedModel: PhoneModel? { picked.flatMap(PhoneModel.init) }
    var seenModel: PhoneModel? { seen.flatMap(PhoneModel.init) }
}
