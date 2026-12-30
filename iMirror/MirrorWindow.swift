import AppKit

struct MirrorWindow: Equatable {
    static let receiver = "com.apple.airplay.receiver"

    let number: CGWindowID
    let frame: CGRect
    let isShown: Bool
    let title: String

    private static let bar: CGFloat = 38
    private static let edge: CGFloat = 8
    private static let smallest: CGFloat = 300
    private static let menuHeight: CGFloat = 60
    private static let blank = CGSize(width: 640, height: 392)

    var picture: CGRect {
        CGRect(x: Self.edge, y: Self.bar, width: frame.width - 2 * Self.edge, height: frame.height - Self.bar - Self.edge)
    }

    var isBlank: Bool { frame.size == Self.blank }

    private static var app: NSRunningApplication? { NSRunningApplication.runningApplications(withBundleIdentifier: receiver).first }

    static func current() -> MirrorWindow? {
        guard let owner = app?.processIdentifier,
              let list = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[CFString: Any]] else { return nil }
        return list.compactMap { MirrorWindow($0, owner: owner) }.max { $0.frame.height * $0.frame.width < $1.frame.height * $1.frame.width }
    }

    static func close() {
        if current() != nil { app?.terminate() }
    }

    static func bringBack() {
        guard let app else { return }
        NSApp.yieldActivation(to: app)
        app.activate(from: .current)
    }

    private init?(_ info: [CFString: Any], owner: pid_t) {
        guard info[kCGWindowOwnerPID] as? pid_t == owner, info[kCGWindowLayer] as? Int == 0,
              let number = info[kCGWindowNumber] as? CGWindowID,
              let bounds = info[kCGWindowBounds], let frame = CGRect(dictionaryRepresentation: bounds as! CFDictionary),
              frame.height > Self.menuHeight else { return nil }
        self.number = number
        self.frame = frame
        title = info[kCGWindowName] as? String ?? ""
        isShown = info[kCGWindowIsOnscreen] as? Bool == true && max(frame.width, frame.height) > Self.smallest
    }
}
