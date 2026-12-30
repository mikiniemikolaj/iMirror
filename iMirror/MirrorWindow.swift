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
    private static let alert = CGSize(width: 200, height: 100)
    private static let raised = 1...8

    var picture: CGRect {
        CGRect(x: Self.edge, y: Self.bar, width: frame.width - 2 * Self.edge, height: frame.height - Self.bar - Self.edge)
    }

    var isBlank: Bool { frame.size == Self.blank }

    private static var app: NSRunningApplication? { NSRunningApplication.runningApplications(withBundleIdentifier: receiver).first }

    private static var windows: [[CFString: Any]] {
        guard let owner = app?.processIdentifier else { return [] }
        let list = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[CFString: Any]] ?? []
        return list.filter { $0[kCGWindowOwnerPID] as? pid_t == owner }
    }

    static func current() -> MirrorWindow? {
        windows.compactMap(MirrorWindow.init).max { $0.frame.height * $0.frame.width < $1.frame.height * $1.frame.width }
    }

    static func hasAlert(in area: CGRect) -> Bool {
        windows.contains {
            guard let layer = $0[kCGWindowLayer] as? Int, raised ~= layer, $0[kCGWindowIsOnscreen] as? Bool == true, let frame = frame(of: $0) else { return false }
            return frame.width > alert.width && frame.height > alert.height && frame.intersects(area)
        }
    }

    static func close() {
        if current() != nil { app?.terminate() }
    }

    static func bringBack() {
        guard let app else { return }
        NSApp.yieldActivation(to: app)
        app.activate(from: .current)
    }

    private static func frame(of info: [CFString: Any]) -> CGRect? {
        info[kCGWindowBounds].flatMap { CGRect(dictionaryRepresentation: $0 as! CFDictionary) }
    }

    private init?(_ info: [CFString: Any]) {
        guard info[kCGWindowLayer] as? Int == 0, let number = info[kCGWindowNumber] as? CGWindowID,
              let frame = Self.frame(of: info), frame.height > Self.menuHeight else { return nil }
        self.number = number
        self.frame = frame
        title = info[kCGWindowName] as? String ?? ""
        isShown = info[kCGWindowIsOnscreen] as? Bool == true && max(frame.width, frame.height) > Self.smallest
    }
}
