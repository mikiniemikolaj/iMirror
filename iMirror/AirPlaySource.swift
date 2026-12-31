import AppKit
import ScreenCaptureKit

final class AirPlaySource: NSObject, PictureSource {
    var onStatus: ((PictureStatus) -> Void)?
    var onFrame: ((CMSampleBuffer) -> Void)?
    var onSound: ((CMSampleBuffer) -> Void)?
    var onFound: (() -> Void)?
    var hasCable: () -> Bool = { false }
    var owner: PictureOwner? { window.map { PictureOwner(name: $0.title) } }
    var form: CGSize? { window?.picture.size }
    var isMuted = false
    var shape = PhoneModel.standard.shape
    var isRecorded = false { didSet { if window != nil { look() } } }

    private struct Need: Equatable {
        let size: CGSize
        let length: CGFloat
        let hasSound: Bool
    }

    var isLeaving: Bool { spare.isLeaving }

    private static let patience = 3.0
    private static let entrance = 1.0
    private static let cable = 5.0

    private let frameQueue = DispatchQueue(label: "pl.michal.iMirror.airplay", qos: .userInteractive)
    private let soundQueue = DispatchQueue(label: "pl.michal.iMirror.sound", qos: .userInteractive)
    private let spare = SpareScreen()
    private var window: MirrorWindow?
    private var need: Need?
    private var begun: Date?
    private var stream: SCStream?
    private var hasAsked = false
    private var isStarting = false
    private var attempt = 0
    private var firstFrame = false
    private var status = PictureStatus.none

    func look() {
        guard AirPlayReceiver.hasWindow else { return }
        prepare()
        let found = MirrorWindow.current()
        let old = window, oldNeed = need
        window = found
        need = found.map { Need(size: $0.frame.size, length: shape.pixels.height / (isRecorded || Self.isSharp ? 1 : 2), hasSound: isRecorded) }
        guard let found else {
            spare.showAlert()
            return drop()
        }
        guard !found.isBlank else { return }
        guard CGPreflightScreenCaptureAccess() else { return ask() }
        guard found.isShown else { return pause() }
        if stream == nil {
            open(found)
        } else if found.number != old?.number {
            stop()
            open(found)
        } else if need != oldNeed {
            stream?.updateConfiguration(setup(for: found)) { _ in }
        }
    }

    func dismiss() {
        MirrorWindow.close()
        depart { MirrorWindow.current() == nil }
    }

    func leave() { depart { true } }

    private func depart(after isDone: @escaping () -> Bool) {
        begun = nil
        drop()
        spare.lower(after: isDone)
    }

    private func prepare() {
        if begun == nil { AirPlayReceiver.leaveFullScreen() }
        let start = begun ?? Date()
        begun = start
        if -start.timeIntervalSinceNow > (hasCable() ? Self.cable : Self.entrance) { spare.raise() }
    }

    private func drop() {
        window = nil
        need = nil
        attempt += 1
        isStarting = false
        stop()
        change(to: .none)
    }

    private func ask() {
        guard !hasAsked else { return }
        hasAsked = true
        change(to: .asking(.recording))
        CGRequestScreenCaptureAccess()
    }

    private func pause() {
        guard stream != nil || status == .none else { return }
        stop()
        change(to: .paused)
    }

    private func open(_ window: MirrorWindow) {
        guard !isStarting else { return }
        isStarting = true
        attempt += 1
        change(to: .starting)
        let current = attempt
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.patience) { [weak self] in
            guard let self, current == attempt, status == .starting else { return }
            Journal.shared.note("AirPlay: no picture for \(Self.patience) s")
            attempt += 1
            isStarting = false
            stop()
        }
        Task { @MainActor in
            defer { if current == attempt { isStarting = false } }
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
                guard current == attempt, let target = content.windows.first(where: { $0.windowID == window.number }) else { return }
                let stream = SCStream(filter: SCContentFilter(desktopIndependentWindow: target), configuration: setup(for: window), delegate: self)
                try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: frameQueue)
                try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: soundQueue)
                self.stream = stream
                frameQueue.sync { firstFrame = false }
                try await stream.startCapture()
            } catch {
                guard current == attempt else { return }
                Journal.shared.note("AirPlay", error)
                stop()
                change(to: .failed(error.localizedDescription))
            }
        }
    }

    private func stop() {
        guard let stream else { return }
        self.stream = nil
        stream.stopCapture { _ in }
    }

    private func change(to newStatus: PictureStatus) {
        guard newStatus != status else { return }
        status = newStatus
        onStatus?(newStatus)
    }

    private static var isSharp: Bool {
        NSApp.windows.first { $0 is PhoneWindow }.map { $0.backingScaleFactor > 1 } ?? true
    }

    private func setup(for window: MirrorWindow) -> SCStreamConfiguration {
        let picture = window.picture
        let scale = (need?.length ?? shape.pixels.height) / max(picture.width, picture.height)
        let setup = SCStreamConfiguration()
        setup.sourceRect = picture
        setup.width = 2 * Int((picture.width * scale / 2).rounded())
        setup.height = 2 * Int((picture.height * scale / 2).rounded())
        setup.scalesToFit = true
        setup.preservesAspectRatio = false
        setup.captureResolution = .best
        setup.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        setup.minimumFrameInterval = CMTime(value: 1, timescale: 120)
        setup.queueDepth = 6
        setup.capturesAudio = need?.hasSound == true
        setup.showsCursor = false
        setup.ignoreShadowsSingleWindow = true
        setup.ignoreGlobalClipSingleWindow = true
        return setup
    }
}

extension AirPlaySource: SCStreamOutput, SCStreamDelegate {
    func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen else { onSound?(buffer); return }
        guard let info = (CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]])?.first,
              info[.status] as? Int == SCFrameStatus.complete.rawValue else { return }
        onFrame?(buffer)
        guard !firstFrame else { return }
        firstFrame = true
        DispatchQueue.main.async { [self] in
            if stream === self.stream { change(to: .live) }
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        DispatchQueue.main.async { [self] in
            guard stream === self.stream else { return }
            Journal.shared.note("AirPlay ended", error)
            self.stream = nil
            window = nil
            change(to: .none)
        }
    }
}
