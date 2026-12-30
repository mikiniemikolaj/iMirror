import Foundation

enum HIDReport: UInt8, CaseIterable {
    case position = 1
    case motion = 2
    case keyboard = 3
    case media = 4

    var length: Int {
        switch self {
        case .position: 5
        case .motion: 7
        case .keyboard: 8
        case .media: 2
        }
    }
}

enum HIDField: UInt8 {
    case array = 0x00
    case value = 0x02
    case constant = 0x03
    case relative = 0x06
}

enum HIDItem {
    case usagePage(UInt16)
    case usage(UInt16)
    case usages(ClosedRange<UInt16>)
    case logical(ClosedRange<Int16>)
    case field(bits: UInt8, count: UInt8)
    case report(HIDReport)
    case application
    case physical
    case end
    case input(HIDField)
    case output(HIDField)

    var bytes: [UInt8] {
        switch self {
        case .usagePage(let page): Self.unsigned(0x04, page)
        case .usage(let usage): Self.unsigned(0x08, usage)
        case .usages(let range): Self.unsigned(0x18, range.lowerBound) + Self.unsigned(0x28, range.upperBound)
        case .logical(let range): Self.signed(0x14, range.lowerBound) + Self.signed(0x24, range.upperBound)
        case .field(let bits, let count): [0x75, bits, 0x95, count]
        case .report(let report): [0x85, report.rawValue]
        case .application: [0xA1, 0x01]
        case .physical: [0xA1, 0x00]
        case .end: [0xC0]
        case .input(let field): [0x81, field.rawValue]
        case .output(let field): [0x91, field.rawValue]
        }
    }

    private static func unsigned(_ tag: UInt8, _ value: UInt16) -> [UInt8] {
        value <= 0xFF ? [tag | 1, UInt8(value)] : [tag | 2] + value.littleEndianBytes
    }

    private static func signed(_ tag: UInt8, _ value: Int16) -> [UInt8] {
        if let small = Int8(exactly: value) { return [tag | 1, UInt8(bitPattern: small)] }
        return [tag | 2] + UInt16(bitPattern: value).littleEndianBytes
    }
}

enum HIDLayout {
    static let map = Data((position + motion + keyboard + media).flatMap(\.bytes))

    private static let buttons: [HIDItem] = [
        .usagePage(0x09), .usages(1...3), .logical(0...1), .field(bits: 1, count: 3), .input(.value),
        .field(bits: 5, count: 1), .input(.constant)
    ]

    private static let position: [HIDItem] = [
        .usagePage(0x01), .usage(0x02), .application, .report(.position), .usage(0x01), .physical
    ] + buttons + [
        .usagePage(0x01), .usage(0x30), .usage(0x31), .logical(0...32767), .field(bits: 16, count: 2), .input(.value),
        .end, .end
    ]

    private static let motion: [HIDItem] = [
        .usagePage(0x01), .usage(0x02), .application, .report(.motion), .usage(0x01), .physical
    ] + buttons + [
        .usagePage(0x01), .usage(0x30), .usage(0x31), .logical(-32767...32767), .field(bits: 16, count: 2), .input(.relative),
        .usage(0x38), .logical(-127...127), .field(bits: 8, count: 1), .input(.relative),
        .usagePage(0x0C), .usage(0x0238), .field(bits: 8, count: 1), .input(.relative),
        .end, .end
    ]

    private static let keyboard: [HIDItem] = [
        .usagePage(0x01), .usage(0x06), .application, .report(.keyboard),
        .usagePage(0x07), .usages(0xE0...0xE7), .logical(0...1), .field(bits: 1, count: 8), .input(.value),
        .field(bits: 8, count: 1), .input(.constant),
        .usagePage(0x08), .usages(1...5), .field(bits: 1, count: 5), .output(.value),
        .field(bits: 3, count: 1), .output(.constant),
        .usagePage(0x07), .usages(0...0xE7), .logical(0...0xE7), .field(bits: 8, count: 6), .input(.array),
        .end
    ]

    private static let media: [HIDItem] = [
        .usagePage(0x0C), .usage(0x01), .application, .report(.media),
        .usages(0...0x03FF), .logical(0...0x03FF), .field(bits: 16, count: 1), .input(.array),
        .end
    ]
}

enum HIDPayload {
    static func position(_ point: CGPoint, isShifted: Bool = false) -> Data {
        let x = axis(point.x)
        return Data([0] + (isShifted ? x ^ 1 : x).littleEndianBytes + axis(point.y).littleEndianBytes)
    }

    static func motion(x: Int16 = 0, y: Int16 = 0, wheel: Int8 = 0, pan: Int8 = 0, buttons: UInt8 = 0) -> Data {
        Data([buttons] + UInt16(bitPattern: x).littleEndianBytes + UInt16(bitPattern: y).littleEndianBytes
            + [UInt8(bitPattern: wheel), UInt8(bitPattern: pan)])
    }

    static func keyboard(_ keys: [UInt8] = [], modifiers: UInt8 = 0) -> Data {
        Data([modifiers, 0] + (keys + [UInt8](repeating: 0, count: 6)).prefix(6))
    }

    static func media(_ usage: UInt16 = 0) -> Data {
        Data(usage.littleEndianBytes)
    }

    private static func axis(_ value: CGFloat) -> UInt16 {
        UInt16((min(max(value, 0), 1) * 32767).rounded())
    }
}

extension UInt16 {
    var littleEndianBytes: [UInt8] { [UInt8(self & 0xFF), UInt8(self >> 8)] }
}
