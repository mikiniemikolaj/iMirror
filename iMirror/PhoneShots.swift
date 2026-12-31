import AppKit
import AVFoundation
import CoreImage

final class PhoneShots: ObservableObject {
    struct Shot: Equatable {
        let place: URL
        let image: NSImage
        let isMovie: Bool
    }

    @Published private(set) var last: Shot?
    @Published private(set) var started: Date?
    @Published private(set) var problem: String?

    var onPicture: (() -> Void)?

    private static let patience = 0.6
    private static let rest = 5.0
    private static let nearly = 0.9

    private let screen: PhoneScreen
    private let queue = DispatchQueue(label: "pl.michal.iMirror.shots", qos: .userInitiated)
    private let painter = CIContext()
    private var movie: MovieFile?
    private var watches: [(feed: FrameFeed, id: UUID)] = []
    private var hiding: DispatchWorkItem?

    init(screen: PhoneScreen) {
        self.screen = screen
    }

    func takePicture() {
        guard screen.state == .live else { return }
        onPicture?()
        withFullFrame { [self] frame in
            guard let image = image(of: frame) else { return report(tr("Nie udało się zrobić zrzutu.")) }
            let name = Self.name
            queue.async { [self] in
                let place = Self.place(for: "png", named: name)
                let isSaved = Self.save(image, at: place)
                DispatchQueue.main.async { [self] in
                    isSaved ? show(Shot(place: place, image: picture(image), isMovie: false)) : report(tr("Nie udało się zapisać zrzutu."))
                }
            }
        }
    }

    func toggleMovie() {
        started == nil ? beginMovie() : endMovie()
    }

    func endMovie() {
        guard started != nil else { return }
        started = nil
        watches.forEach { $0.feed.remove($0.id) }
        watches = []
        let image = screen.frame.flatMap(image)
        queue.async { [self] in
            guard let movie else { return }
            self.movie = nil
            movie.finish { [self] isSaved in
                DispatchQueue.main.async { [self] in
                    screen.isRecorded = started != nil
                    guard isSaved, let image else { return report(tr("Nie udało się zapisać nagrania.")) }
                    show(Shot(place: movie.place, image: picture(image), isMovie: true))
                }
            }
        }
    }

    func hide() {
        hiding?.cancel()
        last = nil
        problem = nil
    }

    func keep(_ isKept: Bool) {
        hiding?.cancel()
        if !isKept { hideLater() }
    }

    func remove(_ shot: Shot) {
        try? FileManager.default.trashItem(at: shot.place, resultingItemURL: nil)
        hide()
    }

    private func beginMovie() {
        guard screen.state == .live else { return }
        hide()
        started = Date()
        withFullFrame { [self] frame in
            guard started != nil, let pixels = CMSampleBufferGetImageBuffer(frame) else { return }
            let size = CGSize(width: CVPixelBufferGetWidth(pixels), height: CVPixelBufferGetHeight(pixels))
            let name = Self.name
            queue.async { [self] in
                movie = try? MovieFile(at: Self.place(for: "mp4", named: name), size: size)
                movie?.begin(with: frame)
                guard movie == nil else { return }
                DispatchQueue.main.async { [self] in
                    endMovie()
                    report(tr("Nie udało się zacząć nagrania."))
                }
            }
            watches = [
                (screen.feed, screen.feed.add { [weak self] in self?.record($0, isSound: false) }),
                (screen.sound, screen.sound.add { [weak self] in self?.record($0, isSound: true) })
            ]
        }
    }

    private func record(_ samples: CMSampleBuffer, isSound: Bool) {
        queue.async { [self] in
            isSound ? movie?.add(sound: samples) : movie?.add(picture: samples)
        }
    }

    private func withFullFrame(_ use: @escaping (CMSampleBuffer) -> Void) {
        let wasRecorded = screen.isRecorded
        var watch: UUID?
        var isDone = false
        func finish(_ frame: CMSampleBuffer?) {
            guard !isDone else { return }
            isDone = true
            watch.map(screen.feed.remove)
            frame.map(use)
            if started == nil { screen.isRecorded = wasRecorded }
        }
        screen.isRecorded = true
        let length = Self.nearly * screen.shape.pixels.height
        if let frame = screen.frame, Self.length(of: frame) > length { return finish(frame) }
        watch = screen.feed.add { frame in
            guard Self.length(of: frame) > length else { return }
            DispatchQueue.main.async { finish(frame) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.patience) { [screen] in finish(screen.frame) }
    }

    private func image(of frame: CMSampleBuffer) -> CGImage? {
        guard let pixels = CMSampleBufferGetImageBuffer(frame) else { return nil }
        let picture = CIImage(cvPixelBuffer: pixels)
        let colors = picture.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)
        return painter.createCGImage(picture, from: picture.extent, format: .RGBA8, colorSpace: colors)
    }

    private func show(_ shot: Shot) {
        problem = nil
        last = shot
        hideLater()
    }

    private func report(_ text: String) {
        problem = text
        hideLater()
    }

    private func hideLater() {
        hiding?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.hide() }
        hiding = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.rest, execute: work)
    }

    private static func length(of frame: CMSampleBuffer) -> Double {
        CMSampleBufferGetImageBuffer(frame).map { Double(max(CVPixelBufferGetWidth($0), CVPixelBufferGetHeight($0))) } ?? 0
    }

    private func picture(_ image: CGImage) -> NSImage {
        let unit = screen.shape.pixels.height / screen.shape.screen.height
        return NSImage(cgImage: image, size: CGSize(width: CGFloat(image.width) / unit, height: CGFloat(image.height) / unit))
    }

    private static func save(_ image: CGImage, at place: URL) -> Bool {
        guard let file = CGImageDestinationCreateWithURL(place as CFURL, "public.png" as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(file, image, nil)
        return CGImageDestinationFinalize(file)
    }

    private static var name: String {
        let clock = DateFormatter()
        clock.locale = Locale(identifier: "en_US_POSIX")
        clock.dateFormat = tr("yyyy-MM-dd 'o' HH.mm.ss")
        return "iPhone " + clock.string(from: Date())
    }

    private static func place(for kind: String, named name: String) -> URL {
        let folder = URL.picturesDirectory.appending(path: "iMirror", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let places = sequence(first: 1) { $0 + 1 }.lazy.map { folder.appending(path: ($0 == 1 ? name : "\(name) \($0)") + "." + kind) }
        return places.first { !FileManager.default.fileExists(atPath: $0.path) } ?? folder.appending(path: name + "." + kind)
    }
}
