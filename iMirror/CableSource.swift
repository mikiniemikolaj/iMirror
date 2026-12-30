import AVFoundation

final class CableSource: NSObject, PictureSource {
    var onStatus: ((PictureStatus) -> Void)?
    var onFrame: ((CMSampleBuffer) -> Void)?
    var onSound: ((CMSampleBuffer) -> Void)?
    var isRecorded = false

    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "pl.michal.iMirror.session")
    private let frameQueue = DispatchQueue(label: "pl.michal.iMirror.cable", qos: .userInteractive)
    private var device: AVCaptureDevice?
    private var hasAsked = false
    private var hasFrame = false
    private var status = PictureStatus.none

    override init() {
        super.init()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange]
        output.setSampleBufferDelegate(self, queue: frameQueue)
        NotificationCenter.default.addObserver(self, selector: #selector(deviceLeft), name: AVCaptureDevice.wasDisconnectedNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(sessionFailed), name: AVCaptureSession.runtimeErrorNotification, object: session)
    }

    func look() {
        guard device == nil else { return }
        guard let found = ScreenDevices.phone() else { return change(to: .none) }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: open(found)
        case .notDetermined: ask()
        default: change(to: .blocked(.camera))
        }
    }

    func leave() {
        device = nil
        change(to: .none)
        sessionQueue.async { [session] in
            session.stopRunning()
            session.inputs.forEach(session.removeInput)
        }
    }

    private func ask() {
        guard !hasAsked else { return }
        hasAsked = true
        change(to: .asking(.camera))
        AVCaptureDevice.requestAccess(for: .video) { [weak self] _ in
            DispatchQueue.main.async { self?.look() }
        }
    }

    private func open(_ found: AVCaptureDevice) {
        device = found
        frameQueue.async { [self] in hasFrame = false }
        if case .failed = status {} else { change(to: .starting) }
        sessionQueue.async { [self] in
            do {
                let input = try AVCaptureDeviceInput(device: found)
                session.beginConfiguration()
                session.inputs.forEach(session.removeInput)
                if session.canAddInput(input) { session.addInput(input) }
                if session.outputs.isEmpty, session.canAddOutput(output) { session.addOutput(output) }
                session.commitConfiguration()
                session.startRunning()
            } catch {
                DispatchQueue.main.async { [self] in
                    device = nil
                    change(to: .failed(error.localizedDescription))
                }
            }
        }
    }

    @objc private func deviceLeft(_ notification: Notification) {
        guard let left = notification.object as? AVCaptureDevice, left.uniqueID == device?.uniqueID else { return }
        leave()
    }

    @objc private func sessionFailed(_ notification: Notification) {
        DispatchQueue.main.async { [self] in leave() }
    }

    private func change(to newStatus: PictureStatus) {
        guard newStatus != status else { return }
        status = newStatus
        onStatus?(newStatus)
    }
}

extension CableSource: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        onFrame?(buffer)
        guard !hasFrame else { return }
        hasFrame = true
        DispatchQueue.main.async { [self] in
            if device != nil { change(to: .live) }
        }
    }
}
