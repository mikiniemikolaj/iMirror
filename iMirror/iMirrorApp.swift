import AppKit
import Combine

@main
@MainActor
final class iMirrorApp: NSObject, NSApplicationDelegate {
    private let screen = PhoneScreen()
    private let remote = PhoneRemote()
    private let sound = PhoneSound()
    private let book = PhoneBook()
    private let update = AppUpdate()
    private let reporter = Reporter()
    private lazy var shots = PhoneShots(screen: screen)
    private lazy var starter = MirrorStarter(screen: screen, remote: remote, book: book)
    private lazy var guide = PhoneGuide(screen: screen, remote: remote, starter: starter, book: book)
    private lazy var stage = PhoneStage(
        screen: screen, remote: remote, sound: sound, shots: shots, guide: guide, starter: starter, book: book, update: update, reporter: reporter
    )
    private var icon: StatusIcon?
    private var links: Set<AnyCancellable> = []

    static func main() {
        let app = NSApplication.shared
        let delegate = iMirrorApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        watchProblems()
        AppLanguage.shared.changes.sink { [stage] in NSApp.mainMenu = MainMenu.make(for: stage) }.store(in: &links)
        remote.watch(screen)
        screen.$state.sink { [sound, shots] state in
            sound.look()
            if state != .live { shots.endMovie() }
        }.store(in: &links)
        screen.$isWired.sink { [sound] in sound.isWired = $0 }.store(in: &links)
        sound.$isMuted.sink { [screen] in screen.isMuted = $0 }.store(in: &links)
        guide.$step.dropFirst().receive(on: DispatchQueue.main).sink { [weak self] _ in self?.startRemote() }.store(in: &links)
        stage.onClose = { [weak self] in self?.rest() }
        watchPhones()
        icon = StatusIcon(
            screen: screen, remote: remote, stage: stage, sound: sound, shots: shots, starter: starter, book: book, update: update
        ) { [weak self] in self?.open() }
        update.isMovieOn = { [shots] in shots.started != nil }
        update.isWindowOpen = { [stage] in stage.isOpen }
        update.start()
        if LoginItem.didLaunchApp || UserDefaults.standard.bool(forKey: AppInstaller.quietly) { NSApp.setActivationPolicy(.accessory) } else { open() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        update.refresh()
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

    func applicationWillTerminate(_ notification: Notification) {
        Journal.shared.note(Reporter.farewell)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard stage.isOpen || !reporter.isOpen else { return true }
        open()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func watchProblems() {
        let journal = Journal.shared
        journal.follow("picture", screen.$state)
        journal.follow("cable", screen.$isWired)
        journal.follow("window open", stage.$isOpen)
        journal.follow("control", remote.$state)
        journal.follow("touches ignored", remote.$isIgnored)
        journal.follow("starting", starter.$state)
        journal.follow("guide", guide.$step.map { $0.map { "\($0)" } ?? "closed" })
        journal.follow("update", update.$state)
        reporter.facts = { [weak self] in self?.facts() ?? [] }
        reporter.secrets = { [book] in book.phones.flatMap { [$0.name, $0.title, $0.window, $0.cable] }.compactMap { $0 } }
        reporter.$isOpen.dropFirst().sink { [weak self] in self?.settle(isReporting: $0) }.store(in: &links)
        reporter.start()
    }

    private func facts() -> [String] {
        [
            "picture: \(screen.state), cable: \(screen.isWired), \(Int(screen.size.width))x\(Int(screen.size.height))",
            "control: \(remote.state), touches ignored: \(remote.isIgnored), away: \(remote.isAway)",
            "starting: \(starter.state), learned: \(starter.isLearned), on: \(starter.isOn)",
            "guide: \(guide.step.map { "\($0)" } ?? "closed")",
            "phones: \(book.phones.count), chosen: \(book.phone.map { "\($0.model.rawValue), seen \($0.seen ?? "never")" } ?? "none")",
            "window: open \(stage.isOpen), on top \(stage.staysOnTop)",
            "AirPlay window: \(AirPlayReceiver.hasWindow), full screen: \(AirPlayReceiver.isFullScreen)",
            "sound: muted \(sound.isMuted), refused \(sound.isDenied)",
            "update: \(update.state)"
        ]
    }

    private func watchPhones() {
        screen.isWelcome = { [book, weak screen] in book.welcomes($0, instead: screen?.owner) }
        screen.$owner.compactMap { $0 }.sink { [book] in book.follow($0) }.store(in: &links)
        screen.$state.combineLatest(remote.$state)
            .filter { $0 == .live || $1 == .ready }
            .sink { [book] _ in book.change { $0.usedAt = Date() } }
            .store(in: &links)
        remote.$state.filter { $0 == .notPaired }.sink { [book] _ in Task { await book.look() } }.store(in: &links)
        screen.fit(book.phone?.model ?? .standard)
        book.chosen.combineLatest(screen.$state, screen.$size, screen.$owner)
            .receive(on: DispatchQueue.main)
            .sink { [book, screen] _ in
                if screen.state == .live, let owner = screen.owner { book.see(screen.form, of: owner) }
                screen.fit(book.phone?.model ?? .standard)
            }
            .store(in: &links)
        remote.onAnswer = { [book, screen] in
            if let owner = screen.owner { book.tie(to: owner, isSure: true) }
        }
        book.chosen.map { $0?.address }.removeDuplicates().sink { [remote] in remote.address = $0 }.store(in: &links)
        stage.onChoose = { [weak self] in self?.choose($0) }
        stage.onRemove = { [weak self] in self?.remove($0) }
        guide.onChoose = { [weak self] in self?.choose($0) }
    }

    private func choose(_ id: Phone.ID) {
        if id != book.current { leaveCurrent() }
        book.choose(id)
        if stage.isOpen { starter.arm() }
    }

    private func remove(_ id: Phone.ID) {
        if id == book.current { leaveCurrent() }
        book.remove(id)
    }

    private func leaveCurrent() {
        guard stage.isOpen else { return }
        starter.stop()
        screen.restart()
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
        settle(isReporting: reporter.isOpen)
    }

    private func settle(isReporting: Bool) {
        NSApp.setActivationPolicy(stage.isOpen || isReporting ? .regular : .accessory)
    }
}
