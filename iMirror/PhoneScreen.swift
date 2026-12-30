import AppKit
import AVFoundation

final class PhoneScreen: ObservableObject {
    @Published private(set) var state = PictureStatus.none
    @Published private(set) var size = CGSize(width: 1206, height: 2622)

    let feed = FrameFeed()
    let sound = FrameFeed()
    var isRecorded = false { didSet { if isRecorded != oldValue { sources.forEach { $0.isRecorded = isRecorded } } } }
    var frame: CMSampleBuffer? { lock.withLock { latest } }

    private let sources: [PictureSource] = [AirPlaySource(), CableSource()]
    private var statuses = [PictureStatus.none, .none]
    private var search: Timer?
    private var isReturning = false
    private var isOn = false
    private let lock = NSLock()
    private var frameSize = CGSize.zero
    private var latest: CMSampleBuffer?

    private var active: Int? { statuses.firstIndex { $0 == .live } ?? statuses.firstIndex { $0 == .starting } }

    func start() {
        isOn = true
        ScreenDevices.allow()
        for (index, source) in sources.enumerated() {
            source.onFrame = { [weak self] in self?.receive($0) }
            source.onSound = { [sound] in sound.send($0) }
            source.onStatus = { [weak self] in self?.follow($0, of: index) }
        }
        look()
        search?.invalidate()
        search = .scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.look() }
    }

    func stop() {
        isOn = false
        search?.invalidate()
        sources.forEach { $0.leave() }
    }

    func look() {
        guard isOn else { return }
        if let active { sources[active].look() } else { sources.forEach { $0.look() } }
    }

    func wake() {
        look()
        guard state == .paused else { return }
        isReturning = true
        MirrorWindow.bringBack()
    }

    private func follow(_ status: PictureStatus, of index: Int) {
        statuses[index] = status
        let shown = active ?? statuses.firstIndex { $0 != .none }
        state = shown.map { statuses[$0] } ?? .none
        if state != .live { lock.withLock { latest = nil } }
        guard state == .live, isReturning else { return }
        isReturning = false
        NSApp.activate()
    }

    private func receive(_ frame: CMSampleBuffer) {
        feed.send(frame)
        guard let pixels = CMSampleBufferGetImageBuffer(frame) else { return }
        let newSize = CGSize(width: CVPixelBufferGetWidth(pixels), height: CVPixelBufferGetHeight(pixels))
        let isNew = lock.withLock {
            defer { (frameSize, latest) = (newSize, frame) }
            return newSize != frameSize
        }
        if isNew { DispatchQueue.main.async { [self] in size = newSize } }
    }
}
