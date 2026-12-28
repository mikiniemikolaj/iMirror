import AVFoundation

final class PhoneScreen: NSObject, ObservableObject {
    enum State: Equatable {
        case askingForCamera
        case cameraDenied
        case waitingForPhone
        case starting
        case live
        case failed(String)
    }

    @Published private(set) var state = State.askingForCamera
    @Published private(set) var size = CGSize(width: 1206, height: 2622)
    @Published private(set) var framesPerSecond = 0

    let feed = FrameFeed()

    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "pl.michal.iMirror.session")
    private let frameQueue = DispatchQueue(label: "pl.michal.iMirror.frames", qos: .userInteractive)
    private var device: AVCaptureDevice?
    private var search: Timer?
    private var frameCount = 0
    private var frameSize = CGSize.zero

    func start() {
        ScreenDevices.allow()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange]
        output.setSampleBufferDelegate(self, queue: frameQueue)
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async { granted ? self?.waitForPhone() : self?.deny() }
        }
    }

    private func deny() {
        state = .cameraDenied
    }

    private func waitForPhone() {
        state = .waitingForPhone
        NotificationCenter.default.addObserver(self, selector: #selector(deviceLeft), name: AVCaptureDevice.wasDisconnectedNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(sessionFailed), name: AVCaptureSession.runtimeErrorNotification, object: session)
        search = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.connectIfPossible()
            self?.updateRate()
        }
    }

    private func connectIfPossible() {
        guard device == nil, let found = ScreenDevices.phone() else { return }
        device = found
        if case .failed = state {} else { state = .starting }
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
                    state = .failed(error.localizedDescription)
                }
            }
        }
    }

    @objc private func deviceLeft(_ notification: Notification) {
        guard let left = notification.object as? AVCaptureDevice, left.uniqueID == device?.uniqueID else { return }
        disconnect()
    }

    @objc private func sessionFailed(_ notification: Notification) {
        DispatchQueue.main.async { [self] in disconnect() }
    }

    private func disconnect() {
        device = nil
        state = .waitingForPhone
        frameQueue.async { [self] in frameSize = .zero }
        sessionQueue.async { [session] in
            session.stopRunning()
            session.inputs.forEach(session.removeInput)
        }
    }

    private func updateRate() {
        frameQueue.async { [self] in
            let count = frameCount
            frameCount = 0
            DispatchQueue.main.async { [self] in framesPerSecond = count }
        }
    }

    private func note(_ pixels: CVPixelBuffer) {
        frameCount += 1
        let newSize = CGSize(width: CVPixelBufferGetWidth(pixels), height: CVPixelBufferGetHeight(pixels))
        guard newSize != frameSize else { return }
        frameSize = newSize
        DispatchQueue.main.async { [self] in
            guard device != nil else { return }
            size = newSize
            state = .live
        }
    }
}

extension PhoneScreen: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixels = CMSampleBufferGetImageBuffer(buffer) else { return }
        feed.send(buffer)
        note(pixels)
    }
}
