import AVFoundation

final class PhonePicture {
    let layer = CALayer()
    private(set) var isVisible = false
    private(set) var isWide = false
    private let upright = AVSampleBufferDisplayLayer()
    private let wide = AVSampleBufferDisplayLayer()

    init() {
        layer.opacity = 0
        for video in [upright, wide] {
            video.videoGravity = .resize
            layer.addSublayer(video)
        }
        wide.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)
        wide.opacity = 0
    }

    func fit(_ screen: CGSize) {
        layer.bounds = CGRect(origin: .zero, size: screen)
        for (video, size) in [(upright, screen), (wide, CGSize(width: screen.height, height: screen.width))] {
            video.bounds = CGRect(origin: .zero, size: size)
            video.position = CGPoint(x: screen.width / 2, y: screen.height / 2)
        }
    }

    func show(_ frame: CMSampleBuffer) {
        guard let pixels = CMSampleBufferGetImageBuffer(frame) else { return }
        let video = CVPixelBufferGetWidth(pixels) > CVPixelBufferGetHeight(pixels) ? wide : upright
        let renderer = video.sampleBufferRenderer
        if renderer.status == .failed { renderer.flush() }
        Self.showImmediately(frame)
        renderer.enqueue(frame)
    }

    func setVisible(_ isVisible: Bool) {
        guard isVisible != self.isVisible else { return }
        self.isVisible = isVisible
        fade(layer, to: isVisible ? 1 : 0, over: 0.3) { [weak self] in
            if self?.isVisible == false { self?.clear() }
        }
    }

    func setWide(_ isWide: Bool) {
        guard isWide != self.isWide else { return }
        self.isWide = isWide
        fade(wide, to: isWide ? 1 : 0, over: 0.35)
    }

    func place(of point: CGPoint) -> CGPoint {
        let video = isWide ? wide : upright
        let inside = video.convert(point, from: layer)
        return CGPoint(x: inside.x / video.bounds.width, y: inside.y / video.bounds.height)
    }

    private func clear() {
        for video in [upright, wide] {
            video.sampleBufferRenderer.flush(removingDisplayedImage: true, completionHandler: nil)
        }
    }

    private func fade(_ layer: CALayer, to opacity: Float, over duration: CFTimeInterval, then finish: (() -> Void)? = nil) {
        let animation = CABasicAnimation(keyPath: "opacity")
        animation.fromValue = layer.presentation()?.opacity ?? layer.opacity
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock(finish)
        layer.opacity = opacity
        layer.add(animation, forKey: "opacity")
        CATransaction.commit()
    }

    private static func showImmediately(_ buffer: CMSampleBuffer) {
        guard let attachments = CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: true),
              CFArrayGetCount(attachments) > 0 else { return }
        let first = unsafeBitCast(CFArrayGetValueAtIndex(attachments, 0), to: CFMutableDictionary.self)
        CFDictionarySetValue(
            first,
            Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
            Unmanaged.passUnretained(kCFBooleanTrue).toOpaque()
        )
    }
}
