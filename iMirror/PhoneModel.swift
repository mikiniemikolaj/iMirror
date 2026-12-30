import CoreGraphics

enum PhoneModel: String, CaseIterable {
    case pro, proMax, air, island, islandPlus, notch, notchPlus, mini13, wide12, wide12Max, mini12, wide11, wide11Pro, wide11Max, home, duo

    static let standard = PhoneModel.pro

    private static let roughness = 0.75
    private static let farthest = 3.0
    private static let sameShape = 0.01

    var name: String {
        switch self {
        case .pro: "iPhone 16 Pro, 17, 17 Pro, 18 Pro"
        case .proMax: "iPhone 16 Pro Max, 17 Pro Max, 18 Pro Max"
        case .air: "iPhone Air"
        case .island: "iPhone 14 Pro, 15, 15 Pro, 16"
        case .islandPlus: "iPhone 14 Pro Max, 15 Plus, 15 Pro Max, 16 Plus"
        case .notch: "iPhone 13, 13 Pro, 14, 16e, 17e"
        case .notchPlus: "iPhone 13 Pro Max, 14 Plus"
        case .mini13: "iPhone 13 mini"
        case .wide12: "iPhone 12, 12 Pro"
        case .wide12Max: "iPhone 12 Pro Max"
        case .mini12: "iPhone 12 mini"
        case .wide11: "iPhone Xʀ, 11"
        case .wide11Pro: "iPhone X, Xs, 11 Pro"
        case .wide11Max: "iPhone Xs Max, 11 Pro Max"
        case .home: "iPhone 8, SE"
        case .duo: "iPhone Duo"
        }
    }

    var shape: PhoneShape { shapes[0] }

    func shape(for picture: CGSize) -> PhoneShape? {
        let ratio = Self.ratio(of: picture)
        return (shapes + (Self.guess(picture)?.shapes ?? [])).first { abs(Self.ratio(of: $0.pixels) - ratio) < Self.sameShape }
    }

    static func exact(_ picture: CGSize, like model: PhoneModel) -> PhoneModel? {
        let size = CGSize(width: min(picture.width, picture.height), height: max(picture.width, picture.height))
        return ([model] + allCases).first { $0.shapes.contains { $0.pixels == size } }
    }

    static func guess(_ picture: CGSize, like model: PhoneModel? = nil) -> PhoneModel? {
        let length = max(picture.width, picture.height), width = min(picture.width, picture.height)
        func distance(_ model: PhoneModel) -> Double {
            model.shapes.map { abs(ratio(of: $0.pixels) * length - width) }.min() ?? .infinity
        }
        guard let best = allCases.map(distance).min(), best < farthest else { return nil }
        return ([model].compactMap { $0 } + allCases).first { distance($0) < best + roughness }
    }

    private static func ratio(of size: CGSize) -> Double { min(size.width, size.height) / max(size.width, size.height, 1) }

    var shapes: [PhoneShape] {
        switch self {
        case .pro:
            [PhoneShape(402, 874, radius: 62, edge: 14.5, cutout: .island(top: 14), millimeters: 149.6, left: [(157, 36), (218, 64), (297, 64)], right: (259, 104), camera: (540, 76))]
        case .proMax:
            [PhoneShape(440, 956, radius: 62, edge: 14.5, cutout: .island(top: 14), millimeters: 163, left: [(177, 36), (265, 64), (351, 64)], right: (290, 104), camera: (591, 76))]
        case .air:
            [PhoneShape(420, 912, radius: 62, edge: 15.5, cutout: .island(top: 14), millimeters: 156.2, left: [(177, 36), (265, 64), (351, 64)], right: (290, 104), camera: (563, 76))]
        case .island:
            [PhoneShape(393, 852, radius: 55, edge: 19, cutout: .island(top: 11), millimeters: 147.6, left: [(161, 36), (222, 64), (301, 64)], right: (263, 104))]
        case .islandPlus:
            [PhoneShape(430, 932, radius: 55, edge: 19, cutout: .island(top: 11), millimeters: 160.9, left: [(176, 36), (256, 64), (346, 64)], right: (271, 104))]
        case .notch:
            [PhoneShape(390, 844, radius: 47.33, edge: 20.5, cutout: .notch(width: 162, height: 33), millimeters: 146.7, left: [(141.5, 34), (205.5, 72), (289.5, 72)], right: (228.5, 117))]
        case .notchPlus:
            [PhoneShape(428, 926, radius: 53.33, edge: 20.5, cutout: .notch(width: 162, height: 33), millimeters: 160.8, left: [(184.5, 34), (247.5, 66), (331.5, 66)], right: (270.5, 105))]
        case .mini13:
            [PhoneShape(375, 812, pixels: CGSize(width: 1080, height: 2340), radius: 46, edge: 21.5, cutout: .notch(width: 175, height: 37), millimeters: 131.5, left: [(142, 34), (213, 75), (308, 75)], right: (237, 122))]
        case .wide12:
            [PhoneShape(390, 844, radius: 47.33, edge: 20.5, cutout: .notch(width: 210, height: 32), millimeters: 146.7, left: [(141.5, 34), (205.5, 72), (289.5, 72)], right: (228.5, 117))]
        case .wide12Max:
            [PhoneShape(428, 926, radius: 53.33, edge: 20.5, cutout: .notch(width: 210, height: 32), millimeters: 160.8, left: [(184.5, 34), (247.5, 66), (331.5, 66)], right: (270.5, 105))]
        case .mini12:
            [PhoneShape(375, 812, pixels: CGSize(width: 1080, height: 2340), radius: 46, edge: 21.5, cutout: .notch(width: 226, height: 35), millimeters: 131.5, left: [(142, 34), (213, 75), (308, 75)], right: (237, 122))]
        case .wide11:
            [PhoneShape(414, 896, pixels: CGSize(width: 828, height: 1792), radius: 41.5, edge: 36, cutout: .notch(width: 230, height: 33), millimeters: 150.9, left: [(154, 35), (224, 69), (313, 69)], right: (247, 113))]
        case .wide11Pro:
            [PhoneShape(375, 812, radius: 39, edge: 26.5, cutout: .notch(width: 209, height: 30), millimeters: 144, left: [(128.5, 35), (191.5, 64), (272.5, 64)], right: (213.5, 105))]
        case .wide11Max:
            [PhoneShape(414, 896, radius: 39, edge: 26.5, cutout: .notch(width: 209, height: 30), millimeters: 158, left: [(144.5, 35), (214.5, 69), (303.5, 69)], right: (237.5, 113))]
        case .home:
            [PhoneShape(375, 667, pixels: CGSize(width: 750, height: 1334), radius: 0, edge: 28.5, ends: 110.5, bodyRadius: 61, cutout: .homeButton, millimeters: 138.4, left: [(114, 36), (188, 68), (269, 68)], right: (188, 68))]
        case .duo:
            [
                PhoneShape(466, 678, radius: 59, edge: 14.5, cutout: .none, millimeters: 116.9, left: [], right: (202, 113)),
                PhoneShape(669, 951, radius: 55, edge: 14.5, cutout: .none, millimeters: 162.3, left: [(112, 63), (186, 63)], right: (202, 113))
            ]
        }
    }
}
