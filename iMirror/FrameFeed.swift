import CoreMedia

final class FrameFeed: @unchecked Sendable {
    typealias Handler = (CMSampleBuffer) -> Void

    private let lock = NSLock()
    private var handlers: [UUID: Handler] = [:]

    func add(_ handler: @escaping Handler) -> UUID {
        let id = UUID()
        lock.withLock { handlers[id] = handler }
        return id
    }

    func remove(_ id: UUID) {
        lock.withLock { handlers[id] = nil }
    }

    func send(_ frame: CMSampleBuffer) {
        lock.withLock { Array(handlers.values) }.forEach { $0(frame) }
    }
}
