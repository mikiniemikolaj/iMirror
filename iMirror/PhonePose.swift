import SwiftUI

struct PhonePose: VectorArithmetic {
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat
    var turn: CGFloat

    static let zero = PhonePose(x: 0, y: 0, scale: 0, turn: 0)
    private static let reach = 450.0

    var center: CGPoint {
        get { CGPoint(x: x, y: y) }
        set { (x, y) = (newValue.x, newValue.y) }
    }

    var angle: CGFloat { -turn * .pi / 2 }

    func frame(of outline: CGSize) -> CGRect {
        let size = Self.size(of: outline, turn: turn)
        return CGRect(x: x - size.width * scale / 2, y: y - size.height * scale / 2, width: size.width * scale, height: size.height * scale)
    }

    var magnitudeSquared: Double {
        x * x + y * y + (scale * scale + turn * turn) * Self.reach * Self.reach
    }

    mutating func scale(by factor: Double) {
        x *= factor
        y *= factor
        scale *= factor
        turn *= factor
    }

    static func size(of outline: CGSize, turn: CGFloat) -> CGSize {
        let across = abs(cos(turn * .pi / 2)), along = abs(sin(turn * .pi / 2))
        return CGSize(width: outline.width * across + outline.height * along, height: outline.width * along + outline.height * across)
    }

    static func + (left: PhonePose, right: PhonePose) -> PhonePose {
        PhonePose(x: left.x + right.x, y: left.y + right.y, scale: left.scale + right.scale, turn: left.turn + right.turn)
    }

    static func - (left: PhonePose, right: PhonePose) -> PhonePose {
        PhonePose(x: left.x - right.x, y: left.y - right.y, scale: left.scale - right.scale, turn: left.turn - right.turn)
    }
}
