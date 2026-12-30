import Foundation

struct AppVersion: Comparable, CustomStringConvertible {
    static let current = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String).flatMap(AppVersion.init)

    static var system: AppVersion? {
        let system = ProcessInfo.processInfo.operatingSystemVersion
        return AppVersion("\(system.majorVersion).\(system.minorVersion).\(system.patchVersion)")
    }

    private let parts: [Int]

    init?(_ text: String) {
        let numbers = text.hasPrefix("v") ? text.dropFirst() : Substring(text)
        let parts = numbers.split(separator: ".", omittingEmptySubsequences: false).map { UInt16($0).map(Int.init) }
        guard (1...4).contains(parts.count), !parts.contains(nil) else { return nil }
        self.parts = parts.compactMap { $0 }
    }

    var description: String { parts.map(String.init).joined(separator: ".") }

    static func == (one: AppVersion, other: AppVersion) -> Bool { one.padded == other.padded }

    static func < (one: AppVersion, other: AppVersion) -> Bool { one.padded.lexicographicallyPrecedes(other.padded) }

    private var padded: [Int] { parts + Array(repeating: 0, count: 4 - parts.count) }
}

struct AppRelease {
    let version: AppVersion
    let page: URL
    let image: URL
    let checksum: String?

    private static let address = URL(string: "https://api.github.com/repos/mikiniemikolaj/iMirror/releases/latest")!
    private static let site = URL(string: "https://github.com/mikiniemikolaj/iMirror/releases/latest")!
    private static let file = "iMirror.dmg"
    private static let session = URLSession(configuration: .ephemeral)
    private static let patience = 20.0
    private static let mark = "sha256:"

    private struct Entry: Decodable {
        struct File: Decodable {
            let name: String
            let digest: String?
            let browser_download_url: URL
        }

        let tag_name: String
        let html_url: URL
        let draft: Bool
        let prerelease: Bool
        let assets: [File]
    }

    static func latest() async throws -> AppRelease? {
        var request = URLRequest(url: address, timeoutInterval: patience)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let found = try? await session.data(for: request)
        switch (found?.1 as? HTTPURLResponse)?.statusCode {
        case 404: return nil
        case 200: return try found.map { try AppRelease($0.0) }
        default: return try await AppRelease(page: posted())
        }
    }

    private static func posted() async throws -> URL {
        var request = URLRequest(url: site, timeoutInterval: patience)
        request.httpMethod = "HEAD"
        let (_, answer) = try await session.data(for: request)
        guard (answer as? HTTPURLResponse)?.statusCode == 200, let page = answer.url else { throw URLError(.badServerResponse) }
        return page
    }

    private init(page: URL) throws {
        let tag = page.lastPathComponent
        guard page.scheme == Self.site.scheme, let version = AppVersion(tag) else { throw URLError(.cannotParseResponse) }
        self.version = version
        self.page = page
        image = page.deletingLastPathComponent().deletingLastPathComponent().appending(path: "download/\(tag)/\(Self.file)")
        checksum = nil
    }

    init(_ data: Data) throws {
        let entry = try JSONDecoder().decode(Entry.self, from: data)
        guard !entry.draft, !entry.prerelease, let version = AppVersion(entry.tag_name),
              let file = entry.assets.first(where: { $0.name.lowercased().hasSuffix(".dmg") }),
              let digest = file.digest?.lowercased(), digest.hasPrefix(Self.mark),
              [entry.html_url, file.browser_download_url].allSatisfy({ $0.scheme == Self.address.scheme }) else { throw URLError(.cannotParseResponse) }
        self.version = version
        page = entry.html_url
        image = file.browser_download_url
        checksum = String(digest.dropFirst(Self.mark.count))
    }

    var isNewer: Bool { AppVersion.current.map { version > $0 } ?? false }

    func download() async throws -> Data {
        let (data, answer) = try await Self.session.data(from: image)
        guard (answer as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
