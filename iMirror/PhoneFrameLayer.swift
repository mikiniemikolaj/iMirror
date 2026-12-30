import QuartzCore

final class PhoneFrameLayer: CALayer {
    let glass = CALayer()
    private let shade = CALayer()
    private let glows = [glow(red: 0.27, green: 0.35, blue: 0.86, alpha: 0.5), glow(red: 0.5, green: 0.24, blue: 0.72, alpha: 0.42)]
    private static let lights = [CGPoint(x: 0.2, y: 0.24), CGPoint(x: 0.88, y: 0.72)]
    private static let drop: CGFloat = 16
    private static let island = CGSize(width: 126, height: 37)
    private static let homeButton: CGFloat = 66

    override init() {
        super.init()
        glass.cornerCurve = .continuous
        glass.masksToBounds = true
        glass.backgroundColor = CGColor(gray: 0, alpha: 1)
        glows.forEach(glass.addSublayer)
        shade.shadowColor = CGColor(gray: 0, alpha: 1)
        shade.shadowOpacity = 0.45
        shade.shadowRadius = 20
        shade.shadowOffset = CGSize(width: 0, height: Self.drop)
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    func fit(_ shape: PhoneShape) {
        let body = shape.bodyInOutline
        bounds = CGRect(origin: .zero, size: shape.outline)
        shade.frame = body
        shade.shadowPath = CGPath(roundedRect: shade.bounds, cornerWidth: shape.bodyRadius, cornerHeight: shape.bodyRadius, transform: nil)
        glass.frame = shape.screenInOutline
        glass.cornerRadius = shape.radius
        for (glow, center) in zip(glows, Self.lights) {
            glow.frame = glass.bounds
            glow.startPoint = center
            glow.endPoint = CGPoint(x: center.x + 1.1, y: center.y + 1.1 * shape.screen.width / shape.screen.height)
        }
        let buttons = shape.buttons.map { Self.button($0, of: shape) }, control = shape.cameraControl.map { Self.cameraControl($0, on: body) }
        sublayers = [shade] + buttons + [Self.metal(body, shape)] + [control].compactMap { $0 } + [Self.border(body, shape), glass] + Self.details(shape)
        Self.sharpen(self)
    }

    func arrange(at point: CGPoint, scale: CGFloat, angle: CGFloat) {
        position = point
        transform = CATransform3DScale(CATransform3DMakeRotation(angle, 0, 0, 1), scale, scale, 1)
        shade.shadowOffset = CGSize(width: Self.drop * sin(angle), height: Self.drop * cos(angle))
    }

    private static func metal(_ body: CGRect, _ shape: PhoneShape) -> CALayer {
        let metal = CAGradientLayer()
        metal.frame = body
        metal.cornerRadius = shape.bodyRadius
        metal.cornerCurve = .continuous
        metal.startPoint = CGPoint(x: 0, y: 0)
        metal.endPoint = CGPoint(x: 1, y: 1)
        metal.colors = [0.8, 0.56, 0.72, 0.5, 0.76].map(titanium)
        metal.locations = [0, 0.22, 0.5, 0.78, 1]
        metal.borderWidth = 1
        metal.borderColor = CGColor(gray: 1, alpha: 0.32)
        return metal
    }

    private static func border(_ body: CGRect, _ shape: PhoneShape) -> CALayer {
        let layer = CALayer()
        layer.frame = body.insetBy(dx: PhoneShape.rim, dy: PhoneShape.rim)
        layer.cornerRadius = shape.bodyRadius - PhoneShape.rim
        layer.cornerCurve = .continuous
        layer.backgroundColor = CGColor(gray: 0.015, alpha: 1)
        layer.borderWidth = 1
        layer.borderColor = CGColor(gray: 0.22, alpha: 1)
        return layer
    }

    private static func cameraControl(_ button: PhoneShape.SideButton, on body: CGRect) -> CALayer {
        let line = CALayer()
        line.frame = CGRect(x: body.maxX - 2, y: button.top, width: 2, height: button.height)
        line.cornerRadius = 1
        line.backgroundColor = CGColor(gray: 0, alpha: 0.4)
        return line
    }

    private static func button(_ button: PhoneShape.SideButton, of shape: PhoneShape) -> CALayer {
        let metal = CAGradientLayer()
        let width = PhoneShape.buttonDepth + 4
        metal.frame = CGRect(x: button.isLeft ? 0 : shape.outline.width - width, y: button.top, width: width, height: button.height)
        metal.cornerRadius = 2
        metal.colors = [0.42, 0.72, 0.42].map(titanium)
        metal.locations = [0, 0.5, 1]
        return metal
    }

    private static func details(_ shape: PhoneShape) -> [CALayer] {
        let screen = shape.screenInOutline
        switch shape.cutout {
        case .none:
            return []
        case .island(let top):
            return [pill(CGRect(x: screen.midX - island.width / 2, y: screen.minY + top, width: island.width, height: island.height), gray: 0)]
        case .notch(let width, let height):
            let notch = CAShapeLayer()
            notch.path = path(ofNotch: CGRect(x: screen.midX - width / 2, y: screen.minY - 1, width: width, height: height + 1))
            notch.fillColor = CGColor(gray: 0.015, alpha: 1)
            return [notch]
        case .homeButton:
            let middle = shape.edge.height / 2, side = homeButton
            let ring = pill(CGRect(x: screen.midX - side / 2, y: screen.maxY + middle - side / 2, width: side, height: side), gray: 0.03)
            ring.cornerCurve = .circular
            ring.borderWidth = 2
            ring.borderColor = CGColor(gray: 0.3, alpha: 1)
            return [ring, pill(CGRect(x: screen.midX - 30, y: screen.minY - middle - 3, width: 60, height: 6), gray: 0.16)]
        }
    }

    private static func pill(_ frame: CGRect, gray: CGFloat) -> CALayer {
        let layer = CALayer()
        layer.frame = frame
        layer.cornerRadius = frame.height / 2
        layer.cornerCurve = .continuous
        layer.backgroundColor = CGColor(gray: gray, alpha: 1)
        return layer
    }

    static func path(ofNotch notch: CGRect) -> CGPath {
        let path = CGMutablePath(), ear = min(6, notch.height / 5), curve = notch.height * 0.62
        path.move(to: CGPoint(x: notch.minX - ear, y: notch.minY))
        path.addArc(tangent1End: CGPoint(x: notch.minX, y: notch.minY), tangent2End: CGPoint(x: notch.minX, y: notch.maxY), radius: ear)
        path.addArc(tangent1End: CGPoint(x: notch.minX, y: notch.maxY), tangent2End: CGPoint(x: notch.maxX, y: notch.maxY), radius: curve)
        path.addArc(tangent1End: CGPoint(x: notch.maxX, y: notch.maxY), tangent2End: CGPoint(x: notch.maxX, y: notch.minY), radius: curve)
        path.addArc(tangent1End: CGPoint(x: notch.maxX, y: notch.minY), tangent2End: CGPoint(x: notch.maxX + ear, y: notch.minY), radius: ear)
        path.addLine(to: CGPoint(x: notch.maxX + ear, y: notch.minY))
        path.closeSubpath()
        return path
    }

    private static func glow(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> CAGradientLayer {
        let glow = CAGradientLayer(), color = CGColor(red: red, green: green, blue: blue, alpha: alpha)
        glow.type = .radial
        glow.colors = [color, color.copy(alpha: 0) ?? color]
        return glow
    }

    private static func titanium(_ light: CGFloat) -> CGColor {
        CGColor(red: light, green: light * 0.965, blue: light * 0.915, alpha: 1)
    }

    private static func sharpen(_ layer: CALayer) {
        layer.contentsScale = 3
        layer.sublayers?.forEach(sharpen)
    }
}
