import AppKit

final class SpareScreen: NSObject {
    private static let settings = "com.apple.airplay" as CFString
    private static let choice = "AirPlayReceiverPreferredDisplayUUID" as CFString
    private static let fullScreen = "AirPlayReceiverTakeoverModeEnabled" as CFString
    private static let system = OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0)
    private static let side: UInt32 = 2590
    private static let pixel = 0.25
    private static let rate = 120.0
    private static let farewell = 2.0
    private static let rest = 30.0
    private static let margin = 2.0

    private let maker = DispatchQueue(label: "pl.michal.iMirror.spareScreen", qos: .userInitiated)
    private var display: CGVirtualDisplay?
    private var corner: CGPoint?
    private var former: String?
    private var front = NSWorkspace.shared.frontmostApplication
    private var next: NSRunningApplication?
    private var isRising = false
    private var visit = 0
    private var quiet = Date.distantPast
    private(set) var isLeaving = false

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appCame), name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }

    func raise() {
        visit += 1
        isLeaving = false
        if let display, CGDisplayIsOnline(display.displayID) == 0 { drop() }
        guard display == nil else {
            returnPointer()
            return returnFront()
        }
        guard !isRising, Date() > quiet, Self.isPossible else { return }
        isRising = true
        maker.async { [self] in
            let made = Self.make()
            DispatchQueue.main.async { [self] in
                isRising = false
                if !isLeaving { use(made) }
                isLeaving = false
            }
        }
    }

    func lower(after isDone: @escaping () -> Bool) {
        guard display != nil || isRising else { return }
        visit += 1
        isLeaving = true
        wait(for: isDone, until: Date() + Self.farewell, visit: visit)
    }

    private func wait(for isDone: @escaping () -> Bool, until end: Date, visit: Int) {
        guard visit == self.visit, display != nil else { return }
        guard !isDone(), Date() < end else { return drop() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.wait(for: isDone, until: end, visit: visit) }
    }

    private func use(_ made: CGVirtualDisplay?) {
        guard let made, CGMainDisplayID() != made.displayID, let name = Self.name(of: made.displayID) else {
            quiet = Date() + Self.rest
            return
        }
        display = made
        corner = Self.corner(besides: made)
        former = Self.preferred == name ? nil : Self.preferred
        Self.preferred = name
    }

    private func drop() {
        isLeaving = false
        guard display != nil else { return }
        display = nil
        Self.preferred = former
    }

    private func returnPointer() {
        guard let display, let pointer = CGEvent(source: nil)?.location, CGDisplayBounds(display.displayID).contains(pointer),
              let corner = Self.corner(besides: display) else { return }
        CGWarpMouseCursorPosition(CGPoint(x: corner.x - Self.margin, y: corner.y - Self.margin))
    }

    private func returnFront() {
        guard let display, let front, !front.isTerminated, NSWorkspace.shared.frontmostApplication?.bundleIdentifier == MirrorWindow.receiver,
              let window = MirrorWindow.current(), CGDisplayBounds(display.displayID).intersects(window.frame) else { return }
        next = front == .current ? nil : front
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func screensChanged(_ notification: Notification) {
        guard let display else { return }
        guard let wanted = Self.corner(besides: display), CGMainDisplayID() != display.displayID else { return drop() }
        guard wanted != corner else { return }
        corner = wanted
        maker.async { Self.place(display) }
    }

    @objc private func appCame(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        guard app.bundleIdentifier != MirrorWindow.receiver else { return returnFront() }
        defer { next = nil }
        guard app == .current, let next else { return front = app }
        NSApp.yieldActivation(to: next)
        next.activate(from: .current)
    }

    private static var isPossible: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(system) && NSClassFromString("CGVirtualDisplay") != nil
            && CFPreferencesCopyAppValue(fullScreen, settings) as? Bool == false && corner() != nil && CGDisplayIsAsleep(CGMainDisplayID()) == 0
    }

    private static var preferred: String? {
        get { CFPreferencesCopyAppValue(choice, settings) as? String }
        set {
            CFPreferencesSetAppValue(choice, newValue as CFString?, settings)
            CFPreferencesAppSynchronize(settings)
        }
    }

    private static func make() -> CGVirtualDisplay? {
        let descriptor = CGVirtualDisplayDescriptor()
        descriptor.name = "iMirror"
        descriptor.vendorID = 0x694D
        descriptor.productID = 1
        descriptor.serialNum = 1
        descriptor.maxPixelsWide = side
        descriptor.maxPixelsHigh = side
        descriptor.sizeInMillimeters = CGSize(width: Double(side) * pixel, height: Double(side) * pixel)
        descriptor.queue = .main
        let display = CGVirtualDisplay(descriptor: descriptor), shape = CGVirtualDisplaySettings()
        shape.hiDPI = 0
        shape.modes = [CGVirtualDisplayMode(width: side, height: side, refreshRate: rate)]
        guard display.apply(shape) else { return nil }
        place(display)
        return display
    }

    private static func place(_ display: CGVirtualDisplay) {
        guard let corner = corner(besides: display), CGDisplayBounds(display.displayID).origin != corner else { return }
        var change: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&change) == .success else { return }
        if CGDisplayIsInMirrorSet(display.displayID) != 0 { CGConfigureDisplayMirrorOfDisplay(change, display.displayID, kCGNullDirectDisplay) }
        CGConfigureDisplayOrigin(change, display.displayID, Int32(corner.x), Int32(corner.y))
        CGCompleteDisplayConfiguration(change, .forSession)
    }

    private static func corner(besides spare: CGVirtualDisplay? = nil) -> CGPoint? {
        var displays = [CGDirectDisplayID](repeating: 0, count: 16), count: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &displays, &count) == .success else { return nil }
        return displays.prefix(Int(count)).filter { $0 != spare?.displayID }.map(CGDisplayBounds)
            .max { $0.maxX + $0.maxY < $1.maxX + $1.maxY }.map { CGPoint(x: $0.maxX, y: $0.maxY) }
    }

    private static func name(of display: CGDirectDisplayID) -> String? {
        CGDisplayCreateUUIDFromDisplayID(display).map { CFUUIDCreateString(nil, $0.takeRetainedValue()) as String }
    }
}
