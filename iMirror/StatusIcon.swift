import AppKit
import Combine
import SwiftUI

@MainActor
final class StatusIcon: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private var links: Set<AnyCancellable> = []

    init(screen: PhoneScreen, remote: PhoneRemote, stage: PhoneStage, sound: PhoneSound, shots: PhoneShots, starter: MirrorStarter, book: PhoneBook, update: AppUpdate, open: @escaping () -> Void) {
        super.init()
        let panel = StatusPanel(screen: screen, remote: remote, stage: stage, sound: sound, shots: shots, starter: starter, book: book, update: update) { [weak popover] in
            popover?.performClose(nil)
            open()
        }
        popover.contentViewController = NSHostingController(rootView: panel)
        popover.behavior = .transient
        item.button?.target = self
        item.button?.action = #selector(toggle)
        screen.$state.combineLatest(remote.$state, remote.$isIgnored)
            .map { StatusSummary(picture: $0, control: $1, isIgnored: $2) }
            .removeDuplicates()
            .sink { [weak self] in self?.show($0) }
            .store(in: &links)
    }

    private func show(_ summary: StatusSummary) {
        let image = NSImage(systemSymbolName: summary.symbol, accessibilityDescription: summary.title)
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = "iMirror: \(summary.title)"
    }

    @objc private func toggle() {
        guard let button = item.button else { return }
        if popover.isShown { return popover.performClose(nil) }
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
}
