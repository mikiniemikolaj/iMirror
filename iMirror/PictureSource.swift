import CoreMedia

enum PictureStatus: Equatable {
    case none
    case blocked(SystemSettings)
    case asking(SystemSettings)
    case starting
    case live
    case paused
    case failed(String)
}

protocol PictureSource: AnyObject {
    var onStatus: ((PictureStatus) -> Void)? { get set }
    var onFrame: ((CMSampleBuffer) -> Void)? { get set }
    var onSound: ((CMSampleBuffer) -> Void)? { get set }
    var onFound: (() -> Void)? { get set }
    var isRecorded: Bool { get set }
    var isMuted: Bool { get set }
    func look()
    func leave()
    func dismiss()
}

extension PictureSource {
    func dismiss() { leave() }
}
