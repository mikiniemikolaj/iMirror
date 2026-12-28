import AVFoundation
import SwiftUI

struct ScreenView: NSViewRepresentable {
    let feed: FrameFeed
    let onTap: (CGPoint) -> Void

    func makeNSView(context: Context) -> ScreenLayerView {
        ScreenLayerView(feed: feed, onTap: onTap)
    }

    func updateNSView(_ view: ScreenLayerView, context: Context) {}

    static func dismantleNSView(_ view: ScreenLayerView, coordinator: ()) {
        view.stop()
    }
}

final class ScreenLayerView: NSView {
    private let display = AVSampleBufferDisplayLayer()
    private let feed: FrameFeed
    private let onTap: (CGPoint) -> Void
    private var watch: UUID?

    init(feed: FrameFeed, onTap: @escaping (CGPoint) -> Void) {
        self.feed = feed
        self.onTap = onTap
        super.init(frame: .zero)
        display.videoGravity = .resize
        layer = display
        wantsLayer = true
        watch = feed.add { [display] frame in
            let renderer = display.sampleBufferRenderer
            if renderer.status == .failed { renderer.flush() }
            Self.showImmediately(frame)
            renderer.enqueue(frame)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        let place = convert(event.locationInWindow, from: nil)
        guard bounds.contains(place), bounds.width > 0, bounds.height > 0 else { return }
        onTap(CGPoint(x: place.x / bounds.width, y: place.y / bounds.height))
    }

    func stop() {
        watch.map(feed.remove)
        watch = nil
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
