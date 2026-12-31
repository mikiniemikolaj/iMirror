import AppKit
import Combine
import SwiftUI

@MainActor
final class StatusIcon: NSObject {
    private static let dotSize: CGFloat = 6

    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let update: AppUpdate
    private var links: Set<AnyCancellable> = []

    init(screen: PhoneScreen, remote: PhoneRemote, stage: PhoneStage, sound: PhoneSound, shots: PhoneShots, starter: MirrorStarter, book: PhoneBook, update: AppUpdate, open: @escaping () -> Void) {
        self.update = update
        super.init()
        let panel = StatusPanel(screen: screen, remote: remote, stage: stage, sound: sound, shots: shots, starter: starter, book: book, update: update) { [weak popover] in
            popover?.performClose(nil)
            open()
        } report: { [weak popover, weak stage] in
            popover?.performClose(nil)
            stage?.report(nil)
        }
        popover.contentViewController = NSHostingController(rootView: Translated(content: panel))
        popover.behavior = .transient
        item.button?.target = self
        item.button?.action = #selector(toggle)
        let summary = screen.$state.combineLatest(remote.$state, remote.$isIgnored, AppLanguage.shared.changes)
            .map { picture, control, isIgnored, _ in StatusSummary(picture: picture, control: control, isIgnored: isIgnored) }
            .removeDuplicates()
        summary.combineLatest(update.$release.map { $0?.version }.removeDuplicates())
            .sink { [weak self] in self?.show($0, news: $1) }
            .store(in: &links)
    }

    private func show(_ summary: StatusSummary, news: AppVersion?) {
        guard let symbol = NSImage(systemSymbolName: summary.symbol, accessibilityDescription: nil) else { return }
        let image = news == nil ? symbol : Self.dotted(symbol), hint = news.map { tr("\(summary.title), jest nowa wersja \($0.description)") } ?? summary.title
        image.isTemplate = true
        image.accessibilityDescription = hint
        item.button?.image = image
        item.button?.toolTip = "iMirror: \(hint)"
    }

    private static func dotted(_ symbol: NSImage) -> NSImage {
        let size = symbol.size
        return NSImage(size: CGSize(width: size.width + 3, height: size.height), flipped: false) { area in
            symbol.draw(in: CGRect(origin: .zero, size: size))
            let dot = CGRect(x: area.maxX - dotSize, y: area.maxY - dotSize, width: dotSize, height: dotSize)
            NSGraphicsContext.current?.compositingOperation = .destinationOut
            NSBezierPath(ovalIn: dot.insetBy(dx: -1.5, dy: -1.5)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            NSBezierPath(ovalIn: dot).fill()
            return true
        }
    }

    @objc private func toggle() {
        guard let button = item.button else { return }
        if popover.isShown { return popover.performClose(nil) }
        update.refresh()
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
}
