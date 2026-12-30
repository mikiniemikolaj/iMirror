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

struct PictureOwner: Equatable {
    let name: String
    var cable: String?
}

protocol PictureSource: AnyObject {
    var owner: PictureOwner? { get }
    var form: CGSize? { get }
    var onStatus: ((PictureStatus) -> Void)? { get set }
    var onFrame: ((CMSampleBuffer) -> Void)? { get set }
    var onSound: ((CMSampleBuffer) -> Void)? { get set }
    var onFound: (() -> Void)? { get set }
    var isRecorded: Bool { get set }
    var isMuted: Bool { get set }
    var isLeaving: Bool { get }
    func look()
    func leave()
    func dismiss()
}

extension PictureSource {
    var form: CGSize? { nil }
    var isLeaving: Bool { false }

    func dismiss() { leave() }
}
