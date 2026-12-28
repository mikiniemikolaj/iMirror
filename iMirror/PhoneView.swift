import AppKit
import AVFoundation

final class PhoneView: NSView {
    enum Zone {
        case screen(CGPoint)
        case corner(PhoneCorner)
        case edge
        case outside
    }

    var onTap: ((CGPoint) -> Bool)?
    var onMove: ((NSEvent) -> Void)?
    var onResize: ((PhoneCorner, NSEvent) -> Void)?
    var onPinch: ((NSEvent) -> Void)?

    private static let grip: CGFloat = 12

    private let phone = PhoneFrameLayer()
    private let picture = PhonePicture()
    private let feed: FrameFeed
    private var watch: UUID?

    init(feed: FrameFeed) {
        self.feed = feed
        super.init(frame: .zero)
        wantsLayer = true
        layer?.insertSublayer(phone, at: 0)
        picture.layer.position = CGPoint(x: phone.glass.bounds.midX, y: phone.glass.bounds.midY)
        phone.glass.addSublayer(picture.layer)
        watch = feed.add { [picture] in picture.show($0) }
        setAccessibilityRole(.group)
        setAccessibilityLabel("iPhone")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    deinit {
        watch.map(feed.remove)
    }

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func arrange(at center: CGPoint, scale: CGFloat, angle: CGFloat) {
        phone.arrange(at: center, scale: scale, angle: angle)
    }

    func showPicture(_ isShown: Bool) {
        picture.setVisible(isShown)
    }

    func setWide(_ isWide: Bool) {
        picture.setWide(isWide)
    }

    func zone(at place: CGPoint) -> Zone {
        guard let layer else { return .outside }
        let spot = phone.convert(place, from: layer)
        if Self.contains(spot, in: phone.glass.frame, radius: PhoneShape.screenRadius) {
            return .screen(picture.place(of: phone.glass.convert(spot, from: phone)))
        }
        let grip = Self.grip / max(hypot(phone.transform.m11, phone.transform.m12), 0.01)
        guard Self.contains(spot, in: phone.bounds.insetBy(dx: -grip, dy: -grip), radius: PhoneShape.bodyRadius + grip) else { return .outside }
        let near = PhoneShape.bodyRadius
        guard min(spot.x, phone.bounds.width - spot.x) < near, min(spot.y, phone.bounds.height - spot.y) < near else { return .edge }
        return .corner(PhoneCorner(isLeft: place.x < phone.position.x, isTop: place.y < phone.position.y))
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .cursorUpdate, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseMoved(with event: NSEvent) { updateCursor(event) }

    override func cursorUpdate(with event: NSEvent) { updateCursor(event) }

    override func mouseDown(with event: NSEvent) {
        let place = convert(event.locationInWindow, from: nil)
        switch zone(at: place) {
        case .screen(let point) where picture.isVisible:
            if onTap?(point) == true { ripple(at: place) }
        case .corner(let corner):
            onResize?(corner, event)
        case .screen, .edge, .outside:
            onMove?(event)
        }
    }

    override func magnify(with event: NSEvent) { onPinch?(event) }

    private func updateCursor(_ event: NSEvent) {
        if case .corner(let corner) = zone(at: convert(event.locationInWindow, from: nil)) {
            corner.cursor.set()
        } else {
            NSCursor.arrow.set()
        }
    }

    private static func contains(_ point: CGPoint, in frame: CGRect, radius: CGFloat) -> Bool {
        CGPath(roundedRect: frame, cornerWidth: radius, cornerHeight: radius, transform: nil).contains(point)
    }

    private func ripple(at place: CGPoint) {
        guard let layer else { return }
        let ring = CAShapeLayer()
        ring.path = CGPath(ellipseIn: CGRect(x: -20, y: -20, width: 40, height: 40), transform: nil)
        ring.fillColor = CGColor(gray: 1, alpha: 0.18)
        ring.strokeColor = CGColor(gray: 1, alpha: 0.95)
        ring.lineWidth = 2
        ring.contentsScale = 3
        ring.opacity = 0
        ring.position = phone.glass.convert(place, from: layer)
        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = 0.4
        grow.toValue = 1.3
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.9
        fade.toValue = 0
        let both = CAAnimationGroup()
        both.animations = [grow, fade]
        both.duration = 0.45
        both.timingFunction = CAMediaTimingFunction(name: .easeOut)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock { ring.removeFromSuperlayer() }
        phone.glass.addSublayer(ring)
        ring.add(both, forKey: "ripple")
        CATransaction.commit()
    }
}
