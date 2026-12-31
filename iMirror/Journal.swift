import Combine
import Foundation

final class Journal: @unchecked Sendable {
    static let shared = Journal()

    let previous: [String]

    private static let longest = 2000
    private static let folder = URL.cachesDirectory.appending(path: Bundle.main.bundleIdentifier ?? "iMirror")
    private static let place = folder.appending(path: "journal.txt")

    private let lock = NSLock()
    private let clock = DateFormatter()
    private var events = Events()
    private var file: FileHandle?
    private var written = 0
    private var links: Set<AnyCancellable> = []

    private init() {
        var old = Events()
        for line in ((try? String(contentsOf: Self.place, encoding: .utf8)) ?? "").split(separator: "\n") {
            let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
            if parts.count == 2 { old.add(parts[1], at: parts[0]) }
        }
        previous = old.lines
        clock.locale = Locale(identifier: "en_US_POSIX")
        clock.dateFormat = "HH:mm:ss.SSS"
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        reopen()
    }

    var lines: [String] { lock.withLock { events.lines } }

    func note(_ text: String) {
        lock.withLock {
            let time = clock.string(from: Date())
            events.add(text, at: time)
            written += 1
            if written > Self.longest { reopen() }
            try? file?.write(contentsOf: Data("\(time) \(text)\n".utf8))
        }
    }

    func note(_ text: String, _ error: Error) {
        let error = error as NSError
        note("\(text): \(error.domain) \(error.code)")
    }

    @MainActor
    func follow<Value: Equatable>(_ name: String, _ values: some Publisher<Value, Never>) {
        values.removeDuplicates().sink { [weak self] in self?.note("\(name): \($0)") }.store(in: &links)
    }

    private func reopen() {
        written = 0
        try? file?.close()
        FileManager.default.createFile(atPath: Self.place.path, contents: Data(events.lines.map { $0 + "\n" }.joined().utf8))
        file = try? FileHandle(forWritingTo: Self.place)
        _ = try? file?.seekToEnd()
    }
}

private struct Events {
    private struct Event {
        let time: String
        let text: String
        var count = 1
        var last = ""
    }

    private static let limit = 160
    private static let near = 6

    private var kept: [Event] = []

    var lines: [String] { kept.map { "\($0.time) \($0.text)" + ($0.count > 1 ? " (\($0.count) times, last \($0.last))" : "") } }

    mutating func add(_ text: String, at time: String) {
        if let same = kept.lastIndex(where: { $0.text == text }), same >= kept.count - Self.near {
            kept[same].count += 1
            kept[same].last = time
        } else {
            kept.append(Event(time: time, text: text))
            if kept.count > Self.limit { kept.removeFirst() }
        }
    }
}
