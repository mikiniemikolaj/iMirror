import AppKit
import Combine

@main
@MainActor
final class iMirrorApp: NSObject, NSApplicationDelegate {
    private let screen = PhoneScreen()
    private let remote = PhoneRemote()
    private let sound = PhoneSound()
    private lazy var shots = PhoneShots(screen: screen)
    private lazy var starter = MirrorStarter(screen: screen, remote: remote)
    private lazy var guide = PhoneGuide(screen: screen, remote: remote, starter: starter)
    private lazy var stage = PhoneStage(screen: screen, remote: remote, sound: sound, shots: shots, guide: guide, starter: starter)
    private var icon: StatusIcon?
    private var links: Set<AnyCancellable> = []

    static func main() {
        let app = NSApplication.shared
        let delegate = iMirrorApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(for: stage)
        remote.watch(screen)
        screen.$state.sink { [sound, shots] state in
            sound.look()
            if state != .live { shots.endMovie() }
        }.store(in: &links)
        screen.$isWired.sink { [sound] in sound.isWired = $0 }.store(in: &links)
        sound.$isMuted.sink { [screen] in screen.isMuted = $0 }.store(in: &links)
        guide.$step.dropFirst().receive(on: DispatchQueue.main).sink { [weak self] _ in self?.startRemote() }.store(in: &links)
        stage.onClose = { [weak self] in self?.rest() }
        icon = StatusIcon(screen: screen, remote: remote, stage: stage, sound: sound, shots: shots, starter: starter) { [weak self] in self?.open() }
        if LoginItem.didLaunchApp { NSApp.setActivationPolicy(.accessory) } else { open() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        guard stage.isOpen else { return }
        remote.connect()
        screen.wake()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        leavePhone()
        guard screen.isLeaving else { return .terminateNow }
        stage.vanish()
        finish()
        return .terminateLater
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        open()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func open() {
        NSApp.setActivationPolicy(.regular)
        let wasOpen = stage.isOpen
        stage.open()
        if !wasOpen {
            guide.beginIfNew()
            starter.arm()
            screen.start()
            startRemote()
        }
        NSApp.activate()
    }

    private func startRemote() {
        if stage.isOpen, guide.needsBluetooth { remote.start() }
    }

    private func leavePhone() {
        starter.stop()
        screen.stop(endsMirroring: starter.isReady)
        remote.stop()
        sound.play()
    }

    private func finish() {
        guard screen.isLeaving else { return NSApp.reply(toApplicationShouldTerminate: true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [self] in finish() }
    }

    private func rest() {
        leavePhone()
        NSApp.setActivationPolicy(.accessory)
    }
}
