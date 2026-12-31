import AppKit

final class PhoneWindow: NSPanel {
    init(content: NSView) {
        super.init(contentRect: .zero, styleMask: [.borderless, .closable, .miniaturizable], backing: .buffered, defer: false)
        title = "iMirror"
        contentView = content
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .none
        tabbingMode = .disallowed
        collectionBehavior = Self.usual
    }

    private static let usual: NSWindow.CollectionBehavior = [.managed, .canJoinAllApplications, .fullScreenNone]
    private static let above: NSWindow.CollectionBehavior = [.managed, .canJoinAllApplications, .canJoinAllSpaces, .fullScreenAuxiliary, .participatesInCycle]

    var staysOnTop = false {
        didSet {
            level = staysOnTop ? .floating : .normal
            if staysOnTop { joinFullScreenApps() } else { collectionBehavior = Self.usual }
        }
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func constrainFrameRect(_ frame: NSRect, to screen: NSScreen?) -> NSRect { frame }

    override func performClose(_ sender: Any?) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            animator().alphaValue = 0
        } completionHandler: { [weak self] in
            self?.close()
        }
    }

    override func performMiniaturize(_ sender: Any?) { miniaturize(sender) }

    override func cancelOperation(_ sender: Any?) {}

    override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(performClose), #selector(performMiniaturize): true
        default: super.validateUserInterfaceItem(item)
        }
    }

    private func joinFullScreenApps() {
        styleMask.insert(.nonactivatingPanel)
        collectionBehavior = Self.above
        styleMask.remove(.nonactivatingPanel)
    }
}
