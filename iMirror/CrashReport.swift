import Foundation

struct CrashReport {
    let date: Date
    let text: String

    private static let folder = URL.libraryDirectory.appending(path: "Logs/DiagnosticReports")
    private static let crash = "309"
    private static let depth = 16

    static func newest(after date: Date) -> CrashReport? {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return files
            .filter { $0.lastPathComponent.hasPrefix("iMirror") && $0.pathExtension == "ips" }
            .compactMap { file in (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate).map { (file: file, date: $0) } }
            .filter { $0.date > date }
            .sorted { $0.date > $1.date }
            .lazy
            .compactMap { CrashReport($0.file, date: $0.date) }
            .first
    }

    private init?(_ file: URL, date: Date) {
        guard let content = try? String(contentsOf: file, encoding: .utf8), let end = content.firstIndex(of: "\n"),
              let header = Self.read(content[..<end]), let body = Self.read(content[end...]),
              header["bundleID"] as? String == Bundle.main.bundleIdentifier, header["bug_type"] as? String == Self.crash else { return nil }
        let exception = body["exception"] as? [String: Any] ?? [:], ending = body["termination"] as? [String: Any] ?? [:]
        let images = body["usedImages"] as? [[String: Any]] ?? [], threads = body["threads"] as? [[String: Any]] ?? []
        let thread = (body["faultingThread"] as? Int).flatMap { threads.indices.contains($0) ? threads[$0] : nil } ?? [:]
        let notes = (body["asi"] as? [String: [String]] ?? [:]).values.flatMap { $0 }
        var lines = [
            "\(header["timestamp"] ?? "") iMirror \(header["app_version"] ?? "") (\(header["build_version"] ?? "")), \(header["os_version"] ?? "")",
            [exception["type"], exception["signal"], exception["codes"], ending["namespace"], ending["indicator"]].compactMap { $0 as? String }.joined(separator: ", "),
            "thread: \(thread["queue"] ?? thread["name"] ?? "unnamed")"
        ] + notes
        if let own = images.first(where: { $0["name"] as? String == "iMirror" }) { lines.append("image: \(own["arch"] ?? "") \(own["uuid"] ?? "")") }
        lines += Self.frames(thread["frames"], of: images)
        if let thrown = body["lastExceptionBacktrace"] { lines += ["exception thrown at:"] + Self.frames(thrown, of: images) }
        self.date = date
        text = lines.joined(separator: "\n")
    }

    private static func read(_ text: Substring) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any]
    }

    private static func frames(_ value: Any?, of images: [[String: Any]]) -> [String] {
        (value as? [[String: Any]] ?? []).prefix(depth).map { frame in
            let image = (frame["imageIndex"] as? Int).flatMap { images.indices.contains($0) ? images[$0]["name"] : nil } ?? "?"
            return ["  \(image) +\(frame["imageOffset"] ?? 0)", frame["symbol"] as? String].compactMap { $0 }.joined(separator: " ")
        }
    }
}
