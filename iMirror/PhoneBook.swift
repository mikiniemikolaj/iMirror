import Combine
import Foundation

@MainActor
final class PhoneBook: ObservableObject {
    @Published private(set) var phones: [Phone] { didSet { UserDefaults.standard.set(try? JSONEncoder().encode(phones), forKey: Self.memory) } }
    @Published private(set) var current: Phone.ID? { didSet { UserDefaults.standard.set(current?.uuidString, forKey: Self.choice) } }
    @Published private(set) var others: [PhoneFinder.Found] = []

    private static let memory = "phones"
    private static let choice = "currentPhone"
    private static let oldPlaces = "mirroringPlaces"

    private var search: Task<Void, Never>?

    init() {
        let saved = UserDefaults.standard.data(forKey: Self.memory).flatMap { try? JSONDecoder().decode([Phone].self, from: $0) } ?? []
        let last = UserDefaults.standard.string(forKey: Self.choice).flatMap(UUID.init)
        phones = saved
        current = saved.contains { $0.id == last } ? last : saved.max { $0.usedAt ?? .distantPast < $1.usedAt ?? .distantPast }?.id
    }

    var phone: Phone? { phones.first { $0.id == current } }
    var chosen: AnyPublisher<Phone?, Never> {
        $phones.combineLatest($current).map { phones, current in phones.first { $0.id == current } }.removeDuplicates().eraseToAnyPublisher()
    }

    func look() async {
        let search = search ?? Task {
            meet(await Task.detached { PhoneFinder.paired() }.value)
            self.search = nil
        }
        self.search = search
        await search.value
    }

    func add(_ found: PhoneFinder.Found) -> Phone.ID {
        if let known = phones.first(where: { $0.address == found.address }) { return known.id }
        let phone = Phone(id: UUID(), address: found.address, name: found.name, places: isNew ? Self.formerPlaces : nil)
        phones.append(phone)
        others.removeAll { $0.address == found.address }
        return phone.id
    }

    func choose(_ id: Phone.ID) {
        if id != current, phones.contains(where: { $0.id == id }) { current = id }
    }

    func rename(_ id: Phone.ID, to title: String) {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        change(id) { $0.title = title.isEmpty || title == $0.name ? nil : title }
    }

    func choose(_ model: PhoneModel?, for id: Phone.ID) {
        change(id) { $0.picked = model?.rawValue }
    }

    func see(_ picture: CGSize, of owner: PictureOwner) {
        change { phone in
            if let cable = owner.cable {
                guard cable == phone.cable, let model = PhoneModel.exact(picture, like: phone.model) else { return }
                if model != phone.model { phone.picked = nil }
                (phone.seen, phone.isSeenExactly) = (model.rawValue, true)
            } else if phone.isSeenExactly != true, let model = PhoneModel.guess(picture, like: phone.seenModel) {
                phone.seen = model.rawValue
            }
        }
    }

    func remove(_ id: Phone.ID) {
        if current == id { current = nil }
        phones.removeAll { $0.id == id }
        Task { await look() }
    }

    func change(_ edit: (inout Phone) -> Void) {
        if let current { change(current, edit) }
    }

    func welcomes(_ owner: PictureOwner, instead shown: PictureOwner? = nil) -> Bool {
        guard let phone, let cable = owner.cable, phone.cable != cable else { return true }
        guard phone.cable == nil, !phones.contains(where: { $0.cable == cable }) else { return false }
        if owner.name == phone.name || !owner.name.isEmpty && phone.window?.contains(owner.name) == true { return true }
        return shown == nil && !phones.contains { $0.name == owner.name }
    }

    func follow(_ owner: PictureOwner) {
        guard owner.cable == nil else { return tie(to: owner, isSure: false) }
        let owners = owners(of: owner.name)
        if let first = owners.first, !owners.contains(where: { $0.id == current }) { choose(first.id) }
    }

    func tie(to owner: PictureOwner, isSure: Bool) {
        guard let phone, isSure || owner.name == phone.name else { return }
        if let cable = owner.cable {
            if phone.cable == nil, welcomes(owner) { change { $0.cable = cable } }
        } else if !owner.name.isEmpty, phone.window != owner.name {
            change { $0.window = owner.name }
        }
    }

    private static var formerPlaces: [Double]? { UserDefaults.standard.array(forKey: oldPlaces) as? [Double] }
    private var isNew: Bool { UserDefaults.standard.object(forKey: Self.memory) == nil }

    private func owners(of title: String) -> [Phone] {
        let known = phones.filter { $0.window == title }
        guard known.isEmpty else { return known }
        let named = phones.filter { title.contains($0.name) }, length = named.map(\.name.count).max()
        return named.filter { $0.name.count == length }
    }

    private func change(_ id: Phone.ID, _ edit: (inout Phone) -> Void) {
        guard let place = phones.firstIndex(where: { $0.id == id }) else { return }
        var phone = phones[place]
        edit(&phone)
        if phone != phones[place] { phones[place] = phone }
    }

    private func meet(_ found: [PhoneFinder.Found]) {
        for new in found {
            phones.first { $0.address == new.address }.map { change($0.id) { $0.name = new.name } }
        }
        let unknown = found.filter { new in !phones.contains { $0.address == new.address } }
        if isNew, let first = unknown.first, unknown.count == 1 || Self.formerPlaces != nil {
            choose(add(first))
            others = Array(unknown.dropFirst())
        } else if unknown != others {
            others = unknown
        }
    }
}
