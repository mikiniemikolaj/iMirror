import QuartzCore

final class PhoneFrameLayer: CALayer {
    let glass = CALayer()
    private let shade = CALayer()
    private static let drop: CGFloat = 16

    override init() {
        super.init()
        bounds = CGRect(origin: .zero, size: PhoneShape.outline)
        let body = PhoneShape.bodyInOutline
        addSublayer(shadow(under: body))
        PhoneShape.buttons.map(Self.button).forEach(addSublayer)
        addSublayer(Self.metal(body))
        addSublayer(Self.cameraControl(body))
        addSublayer(Self.border(body))
        glass.frame = PhoneShape.screenInOutline
        glass.cornerRadius = PhoneShape.screenRadius
        glass.cornerCurve = .continuous
        glass.masksToBounds = true
        glass.backgroundColor = CGColor(gray: 0, alpha: 1)
        glass.addSublayer(Self.glow(at: CGPoint(x: 0.2, y: 0.24), color: CGColor(red: 0.27, green: 0.35, blue: 0.86, alpha: 0.5)))
        glass.addSublayer(Self.glow(at: CGPoint(x: 0.88, y: 0.72), color: CGColor(red: 0.5, green: 0.24, blue: 0.72, alpha: 0.42)))
        addSublayer(glass)
        addSublayer(Self.island())
        Self.sharpen(self)
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    func arrange(at point: CGPoint, scale: CGFloat, angle: CGFloat) {
        position = point
        transform = CATransform3DScale(CATransform3DMakeRotation(angle, 0, 0, 1), scale, scale, 1)
        shade.shadowOffset = CGSize(width: Self.drop * sin(angle), height: Self.drop * cos(angle))
    }

    private func shadow(under body: CGRect) -> CALayer {
        shade.frame = body
        shade.shadowPath = CGPath(roundedRect: shade.bounds, cornerWidth: PhoneShape.bodyRadius, cornerHeight: PhoneShape.bodyRadius, transform: nil)
        shade.shadowColor = CGColor(gray: 0, alpha: 1)
        shade.shadowOpacity = 0.45
        shade.shadowRadius = 20
        shade.shadowOffset = CGSize(width: 0, height: Self.drop)
        return shade
    }

    private static func metal(_ body: CGRect) -> CALayer {
        let metal = CAGradientLayer()
        metal.frame = body
        metal.cornerRadius = PhoneShape.bodyRadius
        metal.cornerCurve = .continuous
        metal.startPoint = CGPoint(x: 0, y: 0)
        metal.endPoint = CGPoint(x: 1, y: 1)
        metal.colors = [0.8, 0.56, 0.72, 0.5, 0.76].map(titanium)
        metal.locations = [0, 0.22, 0.5, 0.78, 1]
        metal.borderWidth = 1
        metal.borderColor = CGColor(gray: 1, alpha: 0.32)
        return metal
    }

    private static func border(_ body: CGRect) -> CALayer {
        let layer = CALayer()
        layer.frame = body.insetBy(dx: PhoneShape.rim, dy: PhoneShape.rim)
        layer.cornerRadius = PhoneShape.screenRadius + PhoneShape.bezel
        layer.cornerCurve = .continuous
        layer.backgroundColor = CGColor(gray: 0.015, alpha: 1)
        layer.borderWidth = 1
        layer.borderColor = CGColor(gray: 0.22, alpha: 1)
        return layer
    }

    private static func cameraControl(_ body: CGRect) -> CALayer {
        let shape = PhoneShape.cameraControl
        let line = CALayer()
        line.frame = CGRect(x: body.maxX - 2, y: shape.top, width: 2, height: shape.height)
        line.cornerRadius = 1
        line.backgroundColor = CGColor(gray: 0, alpha: 0.4)
        return line
    }

    private static func button(_ shape: PhoneShape.SideButton) -> CALayer {
        let metal = CAGradientLayer()
        let width = PhoneShape.buttonDepth + 4
        metal.frame = CGRect(x: shape.isLeft ? 0 : PhoneShape.outline.width - width, y: shape.top, width: width, height: shape.height)
        metal.cornerRadius = 2
        metal.colors = [0.42, 0.72, 0.42].map(titanium)
        metal.locations = [0, 0.5, 1]
        return metal
    }

    private static func island() -> CALayer {
        let layer = CALayer()
        let screen = PhoneShape.screenInOutline
        layer.frame = PhoneShape.island.offsetBy(dx: screen.minX, dy: screen.minY)
        layer.cornerRadius = PhoneShape.island.height / 2
        layer.cornerCurve = .continuous
        layer.backgroundColor = CGColor(gray: 0, alpha: 1)
        return layer
    }

    private static func glow(at center: CGPoint, color: CGColor) -> CALayer {
        let glow = CAGradientLayer()
        let screen = PhoneShape.screen
        glow.type = .radial
        glow.frame = CGRect(origin: .zero, size: screen)
        glow.startPoint = center
        glow.endPoint = CGPoint(x: center.x + 1.1, y: center.y + 1.1 * screen.width / screen.height)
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
