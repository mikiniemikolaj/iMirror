import Foundation
import Network

@MainActor
final class NearbyReceivers {
    struct Receiver: Equatable {
        private static let mirroring: UInt64 = 1 << 7

        let name: String
        let showsScreens: Bool

        init(name: String, features: String?) {
            self.name = name
            let bits = features?.split(separator: ",").first.flatMap { UInt64($0.trimmingCharacters(in: .whitespaces).dropFirst(2), radix: 16) }
            showsScreens = bits.map { $0 & Self.mirroring != 0 } ?? true
        }
    }

    enum Company {
        case none
        case others
        case unknown
    }

    static var ways: NWParameters = {
        let ways = NWParameters.tcp
        ways.includePeerToPeer = true
        return ways
    }()

    private static let service = "_airplay._tcp"
    nonisolated private static let features = "features"

    private let macName = Host.current().localizedName
    private var browser: NWBrowser?
    private var found: [Receiver] = []

    var company: Company {
        if found.contains(where: { $0.name != macName && $0.showsScreens }) { return .others }
        return found.contains { $0.name == macName } ? .none : .unknown
    }

    func watch(_ isOn: Bool) {
        guard isOn != (browser != nil) else { return }
        found = []
        browser?.cancel()
        browser = isOn ? NWBrowser(for: .bonjourWithTXTRecord(type: Self.service, domain: nil), using: Self.ways) : nil
        browser?.browseResultsChangedHandler = { [weak self] results, _ in
            let found = results.compactMap(Self.receiver)
            MainActor.assumeIsolated { self?.found = found }
        }
        browser?.start(queue: .main)
    }

    nonisolated private static func receiver(_ result: NWBrowser.Result) -> Receiver? {
        guard case .service(let name, _, _, _) = result.endpoint else { return nil }
        guard case .bonjour(let record) = result.metadata else { return Receiver(name: name, features: nil) }
        return Receiver(name: name, features: record[features])
    }
}
