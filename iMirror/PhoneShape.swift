import CoreGraphics

struct PhoneShape: Equatable {
    struct SideButton: Equatable {
        let isLeft: Bool
        let top: CGFloat
        let height: CGFloat
    }

    enum Cutout: Equatable {
        case island(top: CGFloat)
        case notch(width: CGFloat, height: CGFloat)
        case homeButton
        case none
    }

    let screen: CGSize
    let pixels: CGSize
    let radius: CGFloat
    let edge: CGSize
    let bodyRadius: CGFloat
    let cutout: Cutout
    let heightInMillimeters: CGFloat
    let buttons: [SideButton]
    let cameraControl: SideButton?

    static let rim: CGFloat = 6
    static let buttonDepth: CGFloat = 2.5
    static let page = CGSize(width: 402, height: 874)

    init(
        _ width: CGFloat, _ height: CGFloat, pixels: CGSize? = nil, radius: CGFloat, edge: CGFloat, ends: CGFloat? = nil, bodyRadius: CGFloat? = nil,
        cutout: Cutout, millimeters: CGFloat, left: [(CGFloat, CGFloat)], right: (CGFloat, CGFloat), camera: (CGFloat, CGFloat)? = nil
    ) {
        screen = CGSize(width: width, height: height)
        self.pixels = pixels ?? CGSize(width: width * 3, height: height * 3)
        self.radius = radius
        self.edge = CGSize(width: edge, height: ends ?? edge)
        self.bodyRadius = bodyRadius ?? radius + edge
        self.cutout = cutout
        heightInMillimeters = millimeters
        buttons = left.map { SideButton(isLeft: true, top: $0.0, height: $0.1) } + [SideButton(isLeft: false, top: right.0, height: right.1)]
        cameraControl = camera.map { SideButton(isLeft: false, top: $0.0, height: $0.1) }
    }

    var body: CGSize { CGSize(width: screen.width + 2 * edge.width, height: screen.height + 2 * edge.height) }
    var outline: CGSize { CGSize(width: body.width + 2 * Self.buttonDepth, height: body.height) }
    var bodyInOutline: CGRect { CGRect(origin: CGPoint(x: Self.buttonDepth, y: 0), size: body) }
    var screenInOutline: CGRect { bodyInOutline.insetBy(dx: edge.width, dy: edge.height) }
    var hasHomeButton: Bool { cutout == .homeButton }
}
