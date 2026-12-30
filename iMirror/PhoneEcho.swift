import CoreMedia
import CoreVideo

final class PhoneEcho {
    private struct Question {
        let id = UUID()
        let point: CGPoint
        let picture: [UInt8]
    }

    var onAnswer: (() -> Void)?
    private(set) var heardAt = Date.distantPast

    private static let distance = 60.0
    private static let reach = 14
    private static let contrast = 12
    private static let enough = 40
    private static let patience = 0.8
    private static let limit = 3

    private let screen: PhoneScreen
    private let onSilence: (Bool) -> Void
    private let lock = NSLock()
    private var question: Question?
    private var place: CGPoint?
    private var misses = 0

    init(screen: PhoneScreen, onSilence: @escaping (Bool) -> Void) {
        self.screen = screen
        self.onSilence = onSilence
        _ = screen.feed.add { [weak self] in self?.look(at: $0) }
    }

    func follow(_ point: CGPoint?) {
        defer { place = point }
        guard let point, let place, isFar(point, from: place), lock.withLock({ question == nil }),
              let frame = screen.frame, let picture = Self.picture(of: frame, around: point) else { return }
        let next = Question(point: point, picture: picture)
        lock.withLock { question = next }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.patience) { [weak self] in self?.giveUp(next.id) }
    }

    func forget() {
        lock.withLock { question = nil }
        place = nil
        misses = 0
        onSilence(false)
    }

    private func isFar(_ point: CGPoint, from place: CGPoint) -> Bool {
        let size = screen.size, unit = max(size.width, size.height) / PhoneShape.screen.height
        return hypot((point.x - place.x) * size.width, (point.y - place.y) * size.height) > Self.distance * unit
    }

    private func look(at frame: CMSampleBuffer) {
        guard let question = lock.withLock({ question }), let picture = Self.picture(of: frame, around: question.point) else { return }
        let changes = zip(picture, question.picture).filter { abs(Int($0) - Int($1)) > Self.contrast }
        guard changes.count >= Self.enough else { return }
        let isAnswered = lock.withLock {
            guard self.question?.id == question.id else { return false }
            self.question = nil
            return true
        }
        if isAnswered { DispatchQueue.main.async { [weak self] in self?.hear() } }
    }

    private func hear() {
        heardAt = Date()
        misses = 0
        onSilence(false)
        onAnswer?()
    }

    private func giveUp(_ id: UUID) {
        let isMissed = lock.withLock {
            guard question?.id == id else { return false }
            question = nil
            return true
        }
        guard isMissed, screen.state == .live else { return }
        misses += 1
        if misses >= Self.limit { onSilence(true) }
    }

    private static func picture(of frame: CMSampleBuffer, around point: CGPoint) -> [UInt8]? {
        guard let pixels = CMSampleBufferGetImageBuffer(frame), CVPixelBufferIsPlanar(pixels) else { return nil }
        CVPixelBufferLockBaseAddress(pixels, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
        guard let light = CVPixelBufferGetBaseAddressOfPlane(pixels, 0) else { return nil }
        let width = CVPixelBufferGetWidthOfPlane(pixels, 0), height = CVPixelBufferGetHeightOfPlane(pixels, 0)
        let row = CVPixelBufferGetBytesPerRowOfPlane(pixels, 0), unit = Double(max(width, height)) / PhoneShape.screen.height
        return (-reach...reach).flatMap { down in
            (-reach...reach).map { across in
                let x = min(max(Int(point.x * Double(width) + Double(across) * unit), 0), width - 1)
                let y = min(max(Int(point.y * Double(height) + Double(down) * unit), 0), height - 1)
                return light.load(fromByteOffset: y * row + x, as: UInt8.self)
            }
        }
    }
}
