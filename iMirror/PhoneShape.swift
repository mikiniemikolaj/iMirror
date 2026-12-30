import CoreGraphics

enum PhoneShape {
    struct SideButton {
        let isLeft: Bool
        let top: CGFloat
        let height: CGFloat
    }

    static let screen = CGSize(width: 402, height: 874)
    static let pixels: CGFloat = 3
    static let screenRadius: CGFloat = 62
    static let bezel: CGFloat = 8.5
    static let rim: CGFloat = 6
    static let edge = bezel + rim
    static let body = CGSize(width: screen.width + 2 * edge, height: screen.height + 2 * edge)
    static let bodyRadius = screenRadius + edge
    static let buttonDepth: CGFloat = 2.5
    static let outline = CGSize(width: body.width + 2 * buttonDepth, height: body.height)
    static let bodyInOutline = CGRect(origin: CGPoint(x: buttonDepth, y: 0), size: body)
    static let screenInOutline = bodyInOutline.insetBy(dx: edge, dy: edge)
    static let island = CGRect(x: (screen.width - 126) / 2, y: 14, width: 126, height: 37)
    static let heightInMillimeters: CGFloat = 149.6

    static let buttons = [
        SideButton(isLeft: true, top: 157, height: 36),
        SideButton(isLeft: true, top: 218, height: 64),
        SideButton(isLeft: true, top: 297, height: 64),
        SideButton(isLeft: false, top: 259, height: 104)
    ]
    static let cameraControl = SideButton(isLeft: false, top: 540, height: 76)
}
