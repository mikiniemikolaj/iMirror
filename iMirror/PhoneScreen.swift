import AppKit
import AVFoundation

final class PhoneScreen: ObservableObject {
    @Published private(set) var state = PictureStatus.none
    @Published private(set) var size = CGSize(width: 1206, height: 2622)
    @Published private(set) var isWired = false
    @Published private(set) var owner: PictureOwner?
    @Published private(set) var guests: [PictureOwner] = []
    @Published private(set) var shape = PhoneModel.standard.shape { didSet { airPlay.shape = shape } }

    let feed = FrameFeed()
    let sound = FrameFeed()
    var isMuted = false { didSet { sources.forEach { $0.isMuted = isMuted } } }
    var isRecorded = false { didSet { if isRecorded != oldValue { sources.forEach { $0.isRecorded = isRecorded } } } }
    var frame: CMSampleBuffer? { lock.withLock { latest } }
    var form: CGSize { statuses.firstIndex { $0 == .live }.flatMap { sources[$0].form } ?? size }
    var isLeaving: Bool { sources.contains(where: \.isLeaving) }

    var isWelcome: (PictureOwner) -> Bool = { _ in true } { didSet { cable.isWelcome = isWelcome } }
    var hasCable: Bool { ScreenDevices.owners.contains(where: isWelcome) }

    private let cable = CableSource()
    private let airPlay = AirPlaySource()
    private lazy var sources: [PictureSource] = [cable, airPlay]
    private lazy var statuses = sources.map { _ in PictureStatus.none }
    private var search: Timer?
    private var isReturning = false
    private var isOn = false
    private var visit = 0
    private static let farewell = 3.0
    private let lock = NSLock()
    private var frameSize = CGSize.zero
    private var latest: CMSampleBuffer?
    private var last = Int.max

    private var active: Int? { statuses.firstIndex { $0 == .live } ?? statuses.firstIndex { $0 == .starting } }

    func start() {
        isOn = true
        airPlay.hasCable = { [weak self] in self?.hasCable == true }
        for (index, source) in sources.enumerated() {
            source.onFrame = { [weak self] in self?.receive($0, from: index) }
            source.onFound = { [weak self] in self?.look() }
            source.onSound = { [sound] in sound.send($0) }
            source.onStatus = { [weak self] in self?.follow($0, of: index) }
        }
        look()
        ScreenDevices.prepare { [weak self] in self?.look() }
        search?.invalidate()
        search = .scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.look() }
    }

    func stop(endsMirroring: Bool = false) {
        isOn = false
        visit += 1
        search?.invalidate()
        sources.forEach { endsMirroring ? $0.dismiss() : $0.leave() }
    }

    func restart() {
        stop(endsMirroring: true)
        start(in: visit, until: Date() + Self.farewell)
    }

    private func start(in visit: Int, until end: Date) {
        guard visit == self.visit else { return }
        guard Date() < end, isLeaving || MirrorWindow.current() != nil else { return start() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.start(in: visit, until: end) }
    }

    func look() {
        guard isOn else { return }
        let others = ScreenDevices.owners.filter { !isWelcome($0) }
        if others != guests { guests = others }
        for (index, source) in sources.enumerated() {
            source.look()
            if statuses[index] == .live { break }
        }
        noticeOwner()
    }

    func fit(_ model: PhoneModel) {
        let next = (state == .live ? model.shape(for: form) : nil) ?? (model.shapes.contains(shape) ? shape : model.shape)
        if next != shape { shape = next }
    }

    func wake() {
        look()
        guard state == .paused else { return }
        isReturning = true
        MirrorWindow.bringBack()
    }

    private func follow(_ status: PictureStatus, of index: Int) {
        statuses[index] = status
        let live = statuses.firstIndex { $0 == .live }
        lock.withLock { last = live ?? .max }
        if live == index { sources.dropFirst(index + 1).forEach { $0.dismiss() } }
        let isCable = live.map { sources[$0] === cable } ?? false
        if isCable != isWired { isWired = isCable }
        noticeOwner()
        let shown = active ?? statuses.firstIndex { $0 != .none }
        state = shown.map { statuses[$0] } ?? .none
        if state != .live { lock.withLock { latest = nil } }
        guard state == .live, isReturning else { return }
        isReturning = false
        NSApp.activate()
    }

    private func noticeOwner() {
        let now = statuses.firstIndex { $0 == .live }.flatMap { sources[$0].owner }
        if now != owner { owner = now }
    }

    private func receive(_ frame: CMSampleBuffer, from index: Int) {
        guard lock.withLock({ index <= last }) else { return }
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
