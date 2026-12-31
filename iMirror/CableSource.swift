import AVFoundation

final class CableSource: NSObject, PictureSource {
    var onStatus: ((PictureStatus) -> Void)?
    var onFrame: ((CMSampleBuffer) -> Void)?
    var onSound: ((CMSampleBuffer) -> Void)?
    var onFound: (() -> Void)?
    var isWelcome: (PictureOwner) -> Bool = { _ in true }
    var owner: PictureOwner? { device.map(ScreenDevices.owner) }
    var isRecorded = false
    var isMuted = false { didSet { sessionQueue.async { [speaker, isMuted] in speaker.volume = isMuted ? 0 : 1 } } }

    private static let patience = 8.0

    private let session = AVCaptureSession()
    private let pictures = AVCaptureVideoDataOutput()
    private let sounds = AVCaptureAudioDataOutput()
    private let speaker = AVCaptureAudioPreviewOutput()
    private let sessionQueue = DispatchQueue(label: "pl.michal.iMirror.session", qos: .userInteractive)
    private let frameQueue = DispatchQueue(label: "pl.michal.iMirror.cable", qos: .userInteractive)
    private let soundQueue = DispatchQueue(label: "pl.michal.iMirror.cableSound", qos: .userInteractive)
    private var device: AVCaptureDevice?
    private var asked: Set<AVMediaType> = []
    private var hasFrame = false
    private var attempt = 0
    private var status = PictureStatus.none

    override init() {
        super.init()
        pictures.alwaysDiscardsLateVideoFrames = true
        pictures.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange]
        pictures.setSampleBufferDelegate(self, queue: frameQueue)
        sounds.setSampleBufferDelegate(self, queue: soundQueue)
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(deviceCame), name: AVCaptureDevice.wasConnectedNotification, object: nil)
        center.addObserver(self, selector: #selector(deviceLeft), name: AVCaptureDevice.wasDisconnectedNotification, object: nil)
        center.addObserver(self, selector: #selector(sessionFailed), name: AVCaptureSession.runtimeErrorNotification, object: session)
    }

    func look() {
        guard device == nil else { return }
        guard let found = ScreenDevices.phones.first(where: { isWelcome(ScreenDevices.owner(of: $0)) }) else { return change(to: .none) }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: open(found)
        case .notDetermined: ask(for: .video) { [weak self] in self?.look() }
        default: change(to: .blocked(.camera))
        }
    }

    func leave() {
        device = nil
        attempt += 1
        change(to: .none)
        sessionQueue.async { [session] in
            session.stopRunning()
            session.inputs.forEach(session.removeInput)
        }
    }

    private func ask(for media: AVMediaType, then act: @escaping () -> Void) {
        guard asked.insert(media).inserted else { return }
        if media == .video { change(to: .asking(.camera)) }
        AVCaptureDevice.requestAccess(for: media) { _ in DispatchQueue.main.async(execute: act) }
    }

    private func open(_ found: AVCaptureDevice) {
        device = found
        frameQueue.async { [self] in hasFrame = false }
        if case .failed = status {} else { change(to: .starting) }
        attempt += 1
        let current = attempt
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.patience) { [weak self] in
            guard let self, current == attempt, status == .starting else { return }
            Journal.shared.note("cable: no picture for \(Self.patience) s")
            leave()
        }
        sessionQueue.async { [self] in
            do {
                let input = try AVCaptureDeviceInput(device: found)
                session.beginConfiguration()
                session.inputs.forEach(session.removeInput)
                if session.canAddInput(input) { session.addInput(input) }
                add(pictures)
                if Self.canHear { addSound() }
                session.commitConfiguration()
                session.startRunning()
            } catch {
                Journal.shared.note("cable", error)
                DispatchQueue.main.async { [self] in
                    device = nil
                    change(to: .failed(error.localizedDescription))
                }
            }
        }
    }

    private func timed(_ buffer: CMSampleBuffer) -> CMSampleBuffer {
        guard isRecorded, let clock = session.synchronizationClock else { return buffer }
        var timing = CMSampleTimingInfo(), copy: CMSampleBuffer?
        guard CMSampleBufferGetSampleTimingInfo(buffer, at: 0, timingInfoOut: &timing) == noErr else { return buffer }
        timing.presentationTimeStamp = CMSyncConvertTime(timing.presentationTimeStamp, from: clock, to: CMClockGetHostTimeClock())
        timing.decodeTimeStamp = .invalid
        CMSampleBufferCreateCopyWithNewTiming(allocator: nil, sampleBuffer: buffer, sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleBufferOut: &copy)
        return copy ?? buffer
    }

    private static var canHear: Bool { AVCaptureDevice.authorizationStatus(for: .audio) == .authorized }

    private func add(_ output: AVCaptureOutput) {
        if !session.outputs.contains(output), session.canAddOutput(output) { session.addOutput(output) }
    }

    private func addSound() {
        add(sounds)
        add(speaker)
        speaker.volume = isMuted ? 0 : 1
    }

    private func listen() {
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined else { return }
        ask(for: .audio) { [weak self] in self?.startListening() }
    }

    private func startListening() {
        guard Self.canHear, device != nil else { return }
        sessionQueue.async { [self] in
            session.beginConfiguration()
            addSound()
            session.commitConfiguration()
        }
    }

    @objc private func deviceCame(_ notification: Notification) {
        guard (notification.object as? AVCaptureDevice)?.modelID == ScreenDevices.model else { return }
        DispatchQueue.main.async { [self] in onFound?() }
    }

    @objc private func deviceLeft(_ notification: Notification) {
        guard let left = notification.object as? AVCaptureDevice, left.uniqueID == device?.uniqueID else { return }
        leave()
    }

    @objc private func sessionFailed(_ notification: Notification) {
        if let error = notification.userInfo?[AVCaptureSessionErrorKey] as? Error { Journal.shared.note("cable ended", error) }
        DispatchQueue.main.async { [self] in leave() }
    }

    private func change(to newStatus: PictureStatus) {
        guard newStatus != status else { return }
        status = newStatus
        onStatus?(newStatus)
    }
}

extension CableSource: AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard output === pictures else {
            onSound?(timed(buffer))
            return
        }
        onFrame?(timed(buffer))
        guard !hasFrame else { return }
        hasFrame = true
        DispatchQueue.main.async { [self] in
            guard device != nil else { return }
            change(to: .live)
            listen()
        }
    }
}
