import AppKit
import SwiftUI

final class ReportWindow: NSWindow {
    private weak var reporter: Reporter?

    init(reporter: Reporter) {
        self.reporter = reporter
        super.init(contentRect: CGRect(origin: .zero, size: ReportView.size), styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        tabbingMode = .disallowed
        [.miniaturizeButton, .zoomButton].forEach { standardWindowButton($0)?.isHidden = true }
        let host = NSHostingView(rootView: Translated(content: ReportView(reporter: reporter)))
        host.sizingOptions = []
        contentView = host
        setContentSize(ReportView.size)
        center()
    }

    func show(over level: NSWindow.Level) {
        title = tr("Zgłoś problem")
        self.level = level
        makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    override func close() {
        super.close()
        reporter?.rest()
    }

    override func becomeKey() {
        super.becomeKey()
        reporter?.refresh()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        super.performKeyEquivalent(with: event) || TextKeys.edit(event)
    }

    override func cancelOperation(_ sender: Any?) { close() }
}
