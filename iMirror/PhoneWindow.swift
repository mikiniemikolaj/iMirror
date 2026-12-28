import AppKit

final class PhoneWindow: NSWindow {
    init(content: NSView) {
        super.init(contentRect: .zero, styleMask: [.borderless, .closable, .miniaturizable], backing: .buffered, defer: false)
        title = "iMirror"
        contentView = content
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        tabbingMode = .disallowed
        collectionBehavior = [.managed, .canJoinAllApplications, .fullScreenNone]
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

    override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(performClose), #selector(performMiniaturize): true
        default: super.validateUserInterfaceItem(item)
        }
    }
}
