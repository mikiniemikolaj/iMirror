import Accelerate
import AppKit
import CoreMedia
import os
import Vision

enum PhoneReader {
    private struct Light {
        static let width = Int(PhoneShape.page.width)

        let height: Int
        let values: [Float]

        init?(_ frame: CMSampleBuffer) {
            guard let pixels = CMSampleBufferGetImageBuffer(frame), CVPixelBufferIsPlanar(pixels) else { return nil }
            let wide = CVPixelBufferGetWidthOfPlane(pixels, 0), high = CVPixelBufferGetHeightOfPlane(pixels, 0)
            guard high > wide, wide >= Self.width else { return nil }
            CVPixelBufferLockBaseAddress(pixels, .readOnly)
            defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
            guard let bytes = CVPixelBufferGetBaseAddressOfPlane(pixels, 0)?.assumingMemoryBound(to: UInt8.self) else { return nil }
            let row = CVPixelBufferGetBytesPerRowOfPlane(pixels, 0), height = 2 * Int((Double(Self.width * high) / Double(2 * wide)).rounded())
            self.height = height
            values = (0..<height).flatMap { y in
                let lines = y * high / height..<(y + 1) * high / height
                return (0..<Self.width).map { x in
                    let part = x * wide / Self.width..<(x + 1) * wide / Self.width
                    let sum = lines.reduce(0) { sum, line in part.reduce(sum) { $0 + Int(bytes[line * row + $1]) } }
                    return Float(sum) / Float(lines.count * part.count)
                }
            }
        }

        func patch(x: Int, y: Int) -> [Float]? {
            guard x >= reach, y >= reach, x + reach < Self.width, y + reach < height else { return nil }
            return PhoneReader.even([Float](unsafeUninitializedCapacity: side * side) { patch, count in
                values.withUnsafeBufferPointer { all in
                    for line in 0..<side {
                        let from = all.baseAddress! + (y - reach + line) * Self.width + x - reach
                        (patch.baseAddress! + line * side).initialize(from: from, count: side)
                    }
                }
                count = side * side
            })
        }
    }

    private struct Look {
        let care: VNRequestTextRecognitionLevel
        let width: Double
    }

    private static let reach = 21
    private static let side = 2 * reach + 1
    private static let columns = stride(from: 30, to: 372, by: 3)
    private static let top = 84
    private static let bottom = 28
    private static let apart = 24.0
    private static let near = 0.03
    private static let level = 0.006
    private static let gap = 0.025
    private static let sharp = 1184.0
    private static let quick = [sharp, 1480, 888]
    private static let grid = (across: 36, down: 78)
    private static let likeEnough: Float = 0.8
    private static let clearlyBest: Float = 0.1
    private static let sameName = 0.6
    private static let sameTitle = 0.9
    private static let titles = [
        "Screen Mirroring", "Klonowanie ekranu", "Bildschirmsynchronisierung", "Recopie de l’écran", "Duplicar pantalla", "Duplica schermo",
        "Espelhamento de Tela", "Projeção de ecrã", "Synchrone weergave", "Zrcadlení obrazovky", "Zrkadlenie obrazovky", "Dubler skærm",
        "Skärmdubblering", "Skjermdeling", "Näytön peilaus", "Képernyő tükrözése", "Oglindire ecran", "Zrcaljenje zaslona", "Ekran Yansıtma",
        "Ekrano dubliavimas", "Duplicació de pantalla", "Phản chiếu màn hình", "Pencerminan Layar"
    ]
    private static let signs = [36.0, 40, 43, 46, 50].compactMap(sign)
    private static let isPrepared = OSAllocatedUnfairLock(initialState: false)

    static func prepare() {
        Task.detached(priority: .utility) {
            var empty: CVPixelBuffer?
            CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, nil, &empty)
            guard let empty else { return }
            _ = lines(in: empty, Look(care: .accurate, width: 64))
            isPrepared.withLock { $0 = true }
        }
    }

    static func mirroringButton(in frame: CMSampleBuffer) -> CGPoint? {
        let best = slots(in: frame)
        if let first = best.first, first.likeness > likeEnough, first.likeness - (best.dropFirst().first?.likeness ?? 0) > clearlyBest { return first.place }
        return titles.lazy.compactMap { place(of: $0, atLeast: sameTitle, in: frame) }.first
    }

    static func slots(in frame: CMSampleBuffer) -> [(place: CGPoint, likeness: Float)] {
        guard let light = Light(frame) else { return [] }
        let lines = Array(stride(from: top, to: light.height - bottom, by: 3)), few = [signs[0], signs[2], signs[4]]
        var found = [[(x: Int, y: Int, likeness: Float)]](repeating: [], count: lines.count)
        found.withUnsafeMutableBufferPointer { found in
            let table = UnsafeMutableBufferPointer(rebasing: found[...])
            DispatchQueue.concurrentPerform(iterations: lines.count) { index in
                table[index] = columns.map { (x: $0, y: lines[index], likeness: likeness(light, x: $0, y: lines[index], few)) }
            }
        }
        var best: [(x: Int, y: Int, likeness: Float)] = []
        for spot in found.joined().sorted(by: { $0.likeness > $1.likeness }) where best.count < 4 {
            if best.allSatisfy({ hypot(Double($0.x - spot.x), Double($0.y - spot.y)) > apart }) { best.append(spot) }
        }
        return best.map { spot in
            let near = (-2...2).flatMap { down in (-2...2).map { (x: spot.x + $0, y: spot.y + down) } }
            let sharp = near.map { (x: $0.x, y: $0.y, likeness: likeness(light, x: $0.x, y: $0.y, signs)) }.max { $0.likeness < $1.likeness } ?? spot
            return (place: CGPoint(x: (Double(sharp.x) + 0.5) / Double(Light.width), y: (Double(sharp.y) + 0.5) / Double(light.height)), likeness: sharp.likeness)
        }.sorted { $0.likeness > $1.likeness }
    }

    static func glance(at frame: CMSampleBuffer) -> [Float] {
        guard let pixels = CMSampleBufferGetImageBuffer(frame), CVPixelBufferIsPlanar(pixels) else { return [] }
        CVPixelBufferLockBaseAddress(pixels, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
        guard let bytes = CVPixelBufferGetBaseAddressOfPlane(pixels, 0)?.assumingMemoryBound(to: UInt8.self) else { return [] }
        let wide = CVPixelBufferGetWidthOfPlane(pixels, 0), high = CVPixelBufferGetHeightOfPlane(pixels, 0), row = CVPixelBufferGetBytesPerRowOfPlane(pixels, 0)
        return (0..<grid.down).flatMap { y in (0..<grid.across).map { x in Float(bytes[(2 * y + 1) * high / (2 * grid.down) * row + (2 * x + 1) * wide / (2 * grid.across)]) } }
    }

    static func difference(_ one: [Float], _ other: [Float]) -> Float {
        guard one.count == other.count, !one.isEmpty else { return 0 }
        return zip(one, other).reduce(0) { $0 + abs($1.0 - $1.1) } / Float(one.count)
    }

    static func place(of name: String, besides known: [CGPoint] = [], atLeast enough: Double = sameName, in frame: CMSampleBuffer) -> CGPoint? {
        guard let pixels = CMSampleBufferGetImageBuffer(frame) else { return nil }
        return looks.lazy.compactMap { look in
            places(of: name, atLeast: enough, in: pixels, look).first { place in !known.contains { hypot($0.x - place.x, $0.y - place.y) < near } }
        }.first
    }

    static func places(of name: String, in frame: CMSampleBuffer) -> [CGPoint] {
        guard let pixels = CMSampleBufferGetImageBuffer(frame) else { return [] }
        return looks.flatMap { places(of: name, atLeast: sameName, in: pixels, $0) }
    }

    private static var looks: [Look] {
        quick.map { Look(care: .fast, width: $0) } + (isPrepared.withLock { $0 } ? [Look(care: .accurate, width: sharp)] : [])
    }

    private static func places(of name: String, atLeast enough: Double, in pixels: CVPixelBuffer, _ look: Look) -> [CGPoint] {
        lines(in: pixels, look)
            .map { (box: $0.box, likeness: likeness($0.text, name)) }
            .filter { $0.likeness > enough }
            .sorted { $0.likeness > $1.likeness }
            .map { CGPoint(x: $0.box.midX, y: 1 - $0.box.midY) }
    }

    private static func lines(in pixels: CVPixelBuffer, _ look: Look) -> [(box: CGRect, text: String)] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = look.care
        request.usesLanguageCorrection = false
        let image = CIImage(cvPixelBuffer: pixels), scale = max(look.width / image.extent.width, 1)
        try? VNImageRequestHandler(ciImage: image.transformed(by: .init(scaleX: scale, y: scale))).perform([request])
        let pieces = (request.results ?? []).compactMap { line in
            line.topCandidates(1).first.map { (box: line.boundingBox, text: $0.string) }
        }
        return pieces.sorted { $0.box.minX < $1.box.minX }.reduce(into: []) { lines, piece in
            let start = lines.firstIndex { abs($0.box.midY - piece.box.midY) < level && abs(piece.box.minX - $0.box.maxX) < gap }
            guard let start else { return lines.append(piece) }
            lines[start] = (box: lines[start].box.union(piece.box), text: lines[start].text + piece.text)
        }
    }

    private static func likeness(_ light: Light, x: Int, y: Int, _ signs: [[Float]]) -> Float {
        guard let patch = light.patch(x: x, y: y) else { return 0 }
        return signs.reduce(0) { max($0, abs(vDSP.dot(patch, $1))) }
    }

    private static func likeness(_ text: String, _ name: String) -> Double {
        let text = plain(text), name = plain(name)
        guard !text.isEmpty, !name.isEmpty else { return 0 }
        return 1 - Double(text.difference(from: name).count) / Double(text.count + name.count)
    }

    private static func plain(_ text: String) -> [Character] {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).filter { $0.isLetter || $0.isNumber }
    }

    private static func sign(_ width: Double) -> [Float]? {
        let look = NSImage.SymbolConfiguration(pointSize: 60, weight: .semibold).applying(.init(hierarchicalColor: .black))
        guard let image = NSImage(systemSymbolName: "rectangle.on.rectangle", accessibilityDescription: nil)?.withSymbolConfiguration(look)?.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
        let size = CGSize(width: width, height: width * Double(image.height) / Double(image.width)), middle = Double(side) / 2
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: middle - size.width / 2, y: middle - size.height / 2, width: size.width, height: size.height))
        guard let bytes = context.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        return even((0..<side).flatMap { y in (0..<side).map { Float(bytes[y * context.bytesPerRow + $0]) } })
    }

    private static func even(_ values: [Float]) -> [Float]? {
        let centered = vDSP.add(-vDSP.mean(values), values), length = vDSP.sumOfSquares(centered).squareRoot()
        return length > Float(values.count).squareRoot() * 2 ? vDSP.divide(centered, length) : nil
    }
}
