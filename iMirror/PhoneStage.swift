import AppKit
import Combine
import SwiftUI

@MainActor
final class PhoneStage: NSObject, ObservableObject {
    @Published private(set) var isBarShown = false
    @Published private(set) var isOpen = false
    @Published private(set) var isListShown = false
    @Published private(set) var staysOnTop = UserDefaults.standard.bool(forKey: PhoneStage.onTop)

    var onClose: (() -> Void)?
    var onChoose: ((Phone.ID) -> Void)?
    var onRemove: ((Phone.ID) -> Void)?

    private static let zoomStep: CGFloat = 1.12
    private static let barSize = CGSize(width: 432, height: 40)
    private static let noticeSize = CGSize(width: 300, height: 34)
    private static let margin = CGSize(width: 46, height: 62)
    private static let topRoom: CGFloat = 52
    private static let smallestHeight: CGFloat = 380
    private static let visiblePart: CGFloat = 90
    private static let previewShare: CGFloat = 0.23
    private static let memory = "phonePlace"
    private static let onTop = "staysOnTop"
    private static let escape: UInt16 = 53

    private let screen: PhoneScreen
    private let remote: PhoneRemote
    private let sound: PhoneSound
    private let shots: PhoneShots
    private let guide: PhoneGuide
    private let starter: MirrorStarter
    private let book: PhoneBook
    private let update: AppUpdate
    private let reporter: Reporter
    private let phone: PhoneView
    private let window: PhoneWindow
    private lazy var message = host(PhoneMessage(stage: self, screen: screen, remote: remote, starter: starter, book: book, update: update, reporter: reporter))
    private lazy var notice = host(RemoteNotice(screen: screen, remote: remote, sound: sound, shots: shots, guide: guide))
    private lazy var bar = host(HoverBar(stage: self, sound: sound, shots: shots))
    private lazy var badge = host(MovieBadge(stage: self, shots: shots))
    private lazy var preview = host(ShotPreview(shots: shots))
    private lazy var lesson = host(GuideView(guide: guide, remote: remote, screen: screen, starter: starter, book: book))
    private lazy var list = host(PhoneList(stage: self, book: book, screen: screen, remote: remote))
    private lazy var news = host(UpdateNotice(update: update, stage: self, guide: guide))
    private lazy var alarm = host(ReportNotice(reporter: reporter, update: update, stage: self, guide: guide))

    private var shape = PhoneModel.standard.shape
    private var pose = PhonePose.zero
    private var target = PhonePose.zero
    private var velocity = PhonePose.zero
    private var spring = Spring()
    private var ticker: CADisplayLink?
    private var lastTick = 0.0
    private var room = CGRect.zero
    private var isApplying = false
    private var isNear = false
    private var landing: Task<Void, Never>?
    private var barHiding: Task<Void, Never>?
    private var links: Set<AnyCancellable> = []
    private var shapes: Set<AnyCancellable> = []

    init(
        screen: PhoneScreen, remote: PhoneRemote, sound: PhoneSound, shots: PhoneShots, guide: PhoneGuide,
        starter: MirrorStarter, book: PhoneBook, update: AppUpdate, reporter: Reporter
    ) {
        self.screen = screen
        self.remote = remote
        self.sound = sound
        self.shots = shots
        self.guide = guide
        self.starter = starter
        self.book = book
        self.update = update
        self.reporter = reporter
        phone = PhoneView(feed: screen.feed)
        window = PhoneWindow(content: phone)
        super.init()
        window.staysOnTop = staysOnTop
        [message, preview, lesson, list, notice, badge, bar, news, alarm].forEach(phone.addSubview)
        [lesson, list, news, alarm].forEach { $0.isHidden = true }
        shots.onPicture = { [weak phone] in phone?.flash() }
        phone.onTouch = { [weak remote, weak starter] touch, point in
            guard let remote, remote.state == .ready, starter?.isBusy == false else { return false }
            switch touch {
            case .began: remote.press(at: point)
            case .moved: remote.drag(to: point)
            case .ended: remote.release()
            }
            return true
        }
        phone.onHover = { [weak remote, weak starter] in if starter?.isBusy == false { remote?.hover(at: $0) } }
        phone.onScroll = { [weak remote, weak starter] in if starter?.isBusy == false { remote?.scroll($0, from: $1, by: $2) } }
        phone.onMove = { [weak self] in self?.move(with: $0) }
        phone.onResize = { [weak self] in self?.resize(from: $0, with: $1) }
        phone.onPinch = { [weak self] in self?.pinch(with: $0) }
        screen.$shape.removeDuplicates().sink { [weak self] in self?.reshape($0) }.store(in: &shapes)
    }

    func open() {
        guard !isOpen else { return reveal() }
        isOpen = true
        target = fit(remembered() ?? standard())
        pose = target
        pose.scale *= 0.94
        apply()
        window.alphaValue = 0
        window.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.25
            window.animator().alphaValue = 1
        }
        settle(to: target)
        guard links.isEmpty else { return }
        watchScreen()
        watchPointer()
        watchKeys()
        NotificationCenter.default.addObserver(self, selector: #selector(windowClosed), name: NSWindow.willCloseNotification, object: window)
        NotificationCenter.default.addObserver(self, selector: #selector(windowMoved), name: NSWindow.didMoveNotification, object: window)
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appActivated), name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }

    @objc private func windowClosed() {
        isOpen = false
        onClose?()
    }

    func reveal() {
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
    }

    func push(_ button: PhoneButton) { remote.push(button) }

    @objc func goHome() { push(.home) }

    @objc func showApps() { push(.apps) }

    @objc func lockPhone() { push(.lock) }

    @objc func toggleSound(_ sender: Any?) { sound.toggle() }

    @objc func showGuide(_ sender: Any?) {
        hidePhones()
        guide.begin()
    }

    @objc func findMirroring(_ sender: Any?) {
        hidePhones()
        guide.learnAgain()
    }

    @objc func showPhones() {
        reveal()
        isListShown = true
    }

    func hidePhones() { isListShown = false }

    @objc func addPhone(_ sender: Any?) {
        reveal()
        hidePhones()
        if let found = sender as? PhoneFinder.Found { guide.add(found) } else { guide.add() }
    }

    func choose(_ id: Phone.ID) {
        hidePhones()
        onChoose?(id)
    }

    func remove(_ id: Phone.ID) { onRemove?(id) }

    @objc func takePicture(_ sender: Any?) { shots.takePicture() }

    @objc func toggleMovie(_ sender: Any?) { shots.toggleMovie() }

    @objc func checkForUpdates(_ sender: Any?) {
        reveal()
        hidePhones()
        update.check()
    }

    @objc func toggleUpdates(_ sender: Any?) { update.isOn.toggle() }
    @objc func report(_ sender: Any?) { reporter.open(over: window.level) }
    @objc func chooseLanguage(_ item: NSMenuItem) { AppLanguage.shared.choice = item.representedObject as? Language }

    func close() { window.performClose(nil) }
    func vanish() { window.orderOut(nil) }

    func minimize() { window.performMiniaturize(nil) }

    @objc func toggleOnTop() {
        staysOnTop.toggle()
        window.staysOnTop = staysOnTop
        UserDefaults.standard.set(staysOnTop, forKey: Self.onTop)
    }

    @objc func makeBigger() { zoom(to: target.scale * Self.zoomStep) }

    @objc func makeSmaller() { zoom(to: target.scale / Self.zoomStep) }

    @objc func showRealSize() { zoom(to: realScale()) }

    private func zoom(to scale: CGFloat) {
        var next = target
        next.scale = scale
        settle(to: fit(next))
    }

    private func host(_ view: some View) -> NSView {
        let host = StageHost(rootView: AnyView(Translated(content: view)))
        host.sizingOptions = []
        return host
    }

    private func watchScreen() {
        screen.$state.combineLatest(screen.$size)
            .map { state, size in [state == .live, state == .live && size.width > size.height] }
            .removeDuplicates()
            .sink { [weak self] in self?.show(isLive: $0[0], isWide: $0[1]) }
            .store(in: &links)
        let isFree = $isListShown.combineLatest(guide.$step).map { !$0 && $1 == nil }
        let places: [(NSView, AnyPublisher<Bool, Never>)] = [
            (preview, shots.$last.map { $0 != nil }.eraseToAnyPublisher()),
            (lesson, guide.$step.map { $0 != nil }.eraseToAnyPublisher()),
            (list, $isListShown.eraseToAnyPublisher()),
            (news, update.$isShown.combineLatest(isFree).map { $0 && $1 }.eraseToAnyPublisher()),
            (alarm, reporter.$isShown.combineLatest(update.$isShown, isFree).map { $0 && !$1 && $2 }.eraseToAnyPublisher())
        ]
        for (view, isShown) in places {
            isShown
                .map { $0 ? Just(true).eraseToAnyPublisher() : Just(false).delay(for: .seconds(0.5), scheduler: DispatchQueue.main).eraseToAnyPublisher() }
                .switchToLatest()
                .sink { [weak view] in view?.isHidden = !$0 }
                .store(in: &links)
        }
    }

    private func show(isLive: Bool, isWide: Bool) {
        phone.showPicture(isLive)
        if isLive, isOpen { window.orderFrontRegardless() }
        phone.setWide(isWide)
        remote.fit(shape, isWide: isWide)
        message.isHidden = false
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            message.animator().alphaValue = isLive ? 0 : 1
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated { self?.hideMessageIfLive() }
        }
        guard target.turn != (isWide ? 1 : 0) else { return }
        var next = target
        next.turn = isWide ? 1 : 0
        settle(to: fit(next), spring: Spring(duration: 0.6, bounce: 0.1))
    }

    private func reshape(_ next: PhoneShape) {
        let ratio = shape.outline.height / next.outline.height
        shape = next
        phone.fit(next)
        remote.fit(next, isWide: target.turn == 1)
        pose.scale *= ratio
        target.scale *= ratio
        guard isOpen else { return }
        apply()
        settle(to: fit(target))
    }

    private func frame(of pose: PhonePose) -> CGRect { pose.frame(of: shape.outline) }

    @objc private func appActivated(_ notification: Notification) {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        guard isOpen, app?.bundleIdentifier == MirrorWindow.receiver else { return }
        window.orderFrontRegardless()
        screen.look()
    }

    private func hideMessageIfLive() {
        message.isHidden = screen.state == .live
    }
}

extension PhoneStage {
    private func move(with event: NSEvent) {
        stop()
        window.performDrag(with: event)
    }

    @objc private func windowMoved() {
        guard !isApplying else { return }
        pose.x += window.frame.minX - room.minX
        pose.y += window.frame.minY - room.minY
        room = window.frame
        target = pose
        landing?.cancel()
        landing = Task { [weak self] in
            repeat { try? await Task.sleep(for: .milliseconds(120)) } while !Task.isCancelled && NSEvent.pressedMouseButtons != 0
            guard !Task.isCancelled, let self else { return }
            settle(to: fit(pose, isWhole: false))
        }
    }

    private func resize(from corner: PhoneCorner, with event: NSEvent) {
        stop()
        let start = pose
        let anchor = corner.opposite.point(in: frame(of: start))
        let origin = NSEvent.mouseLocation
        let reach = CGVector(dx: origin.x - anchor.x, dy: origin.y - anchor.y)
        let length = max(reach.dx * reach.dx + reach.dy * reach.dy, 1)
        window.trackEvents(matching: [.leftMouseDragged, .leftMouseUp], timeout: .infinity, mode: .eventTracking) { event, end in
            guard let event, event.type != .leftMouseUp else { return end.pointee = true }
            let now = NSEvent.mouseLocation
            let ratio = ((now.x - anchor.x) * reach.dx + (now.y - anchor.y) * reach.dy) / length
            stretch(from: start, around: anchor, to: start.scale * ratio)
        }
        settle(to: fit(pose, isWhole: false))
    }

    private func pinch(with event: NSEvent) {
        switch event.phase {
        case .began: stop()
        case .changed: stretch(from: pose, around: pose.center, to: pose.scale * (1 + event.magnification))
        case .ended, .cancelled: settle(to: fit(pose, isWhole: false))
        default: break
        }
    }

    private func stretch(from start: PhonePose, around anchor: CGPoint, to scale: CGFloat) {
        let limits = limits(for: start)
        var next = start
        next.scale = min(max(scale, limits.lowerBound * 0.96), limits.upperBound * 1.04)
        let ratio = next.scale / start.scale
        next.center = CGPoint(x: anchor.x + (start.x - anchor.x) * ratio, y: anchor.y + (start.y - anchor.y) * ratio)
        pose = next
        target = next
        apply()
    }

    @objc private func screensChanged() {
        settle(to: fit(target))
    }
}

extension PhoneStage {
    private func settle(to pose: PhonePose, spring: Spring = Spring(duration: 0.45, bounce: 0.16)) {
        target = pose
        self.spring = spring
        guard window.isVisible, window.screen != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return finish() }
        guard ticker == nil else { return }
        lastTick = 0
        ticker = phone.displayLink(target: self, selector: #selector(tick))
        ticker?.add(to: .main, forMode: .common)
    }

    @objc private func tick(_ link: CADisplayLink) {
        let step = lastTick == 0 ? link.duration : min(link.targetTimestamp - lastTick, 1.0 / 30)
        lastTick = link.targetTimestamp
        spring.update(value: &pose, velocity: &velocity, target: target, deltaTime: step)
        if (pose - target).magnitudeSquared < 0.02, velocity.magnitudeSquared < 4 { finish() } else { apply() }
    }

    private func finish() {
        stop()
        pose = target
        apply()
        remember()
        followPointer()
    }

    private func stop() {
        landing?.cancel()
        ticker?.invalidate()
        ticker = nil
        velocity = .zero
    }

    private func apply() {
        let frame = frame(of: pose)
        let middle = CGPoint(x: frame.midX, y: frame.midY)
        let area = area(around: middle)
        let barMiddle = Self.keep(middle.x, wide: Self.barSize.width, in: area)
        let side = max(Self.margin.width, Self.barSize.width / 2 + abs(barMiddle - middle.x) - frame.width / 2)
        room = frame.insetBy(dx: -side, dy: -Self.margin.height).integral
        isApplying = true
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        window.setFrame(room, display: false)
        phone.arrange(at: inside(middle), scale: pose.scale, angle: pose.angle)
        let isUpright = pose.turn.rounded() == 0
        let glass = CGSize(width: shape.screen.width * pose.scale, height: shape.screen.height * pose.scale)
        place(message, size: glass, middle: middle)
        place(lesson, size: glass, middle: middle)
        place(list, size: isUpright ? glass : CGSize(width: glass.height, height: glass.width), middle: middle)
        let inset = 10 * pose.scale
        let across = (isUpright ? shape.edge.width : shape.edge.height) * pose.scale, along = (isUpright ? shape.edge.height : shape.edge.width) * pose.scale
        let length = max(frame.width, frame.height) * Self.previewShare
        let corner = CGRect(x: frame.minX + across + inset, y: frame.minY + along + inset, width: length, height: length)
        place(bar, size: Self.barSize, middle: CGPoint(x: barMiddle, y: frame.maxY + 8 + Self.barSize.height / 2))
        place(badge, size: Self.barSize, middle: CGPoint(x: barMiddle, y: frame.maxY + 6 + Self.barSize.height / 2))
        place(preview, size: corner.size, middle: CGPoint(x: corner.midX, y: corner.midY))
        let card = CGSize(width: min(frame.width - 2 * inset, NoticeCard.size.width), height: NoticeCard.size.height)
        let drop = isUpright ? PhoneMessage.top * pose.scale : inset
        for view in [news, alarm] { place(view, size: card, middle: CGPoint(x: middle.x, y: frame.maxY - drop - card.height / 2)) }
        place(notice, size: Self.noticeSize, middle: CGPoint(x: Self.keep(middle.x, wide: Self.noticeSize.width, in: area), y: frame.minY - 9 - Self.noticeSize.height / 2))
        CATransaction.commit()
        isApplying = false
    }

    private static func keep(_ x: CGFloat, wide width: CGFloat, in area: CGRect) -> CGFloat {
        min(max(x, area.minX + width / 2), area.maxX - width / 2)
    }

    private func inside(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - room.minX, y: room.maxY - point.y)
    }

    private func place(_ view: NSView, size: CGSize, middle: CGPoint) {
        let middle = inside(middle)
        let frame = CGRect(x: middle.x - size.width / 2, y: middle.y - size.height / 2, width: size.width, height: size.height)
        view.frame = ticker == nil ? phone.backingAlignedRect(frame, options: .alignAllEdgesNearest) : frame
    }
}

extension PhoneStage {
    private func area(around point: CGPoint) -> CGRect {
        let screen = NSScreen.screens.first { $0.frame.contains(point) } ?? window.screen ?? .main
        return screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1280, height: 720)
    }

    private func limits(for pose: PhonePose) -> ClosedRange<CGFloat> {
        let area = area(around: pose.center), size = PhonePose.size(of: shape.outline, turn: pose.turn.rounded())
        let largest = min((area.height - Self.topRoom - 8) / size.height, (area.width - 16) / size.width)
        return min(Self.smallestHeight / shape.outline.height, largest)...largest
    }

    private func fit(_ pose: PhonePose, isWhole: Bool = true) -> PhonePose {
        let limits = limits(for: pose)
        var next = pose
        next.scale = min(max(pose.scale, limits.lowerBound), limits.upperBound)
        next.turn = pose.turn.rounded()
        let area = area(around: pose.center), size = frame(of: next).size
        let leftover = CGSize(width: Self.visiblePart - size.width / 2, height: Self.visiblePart - size.height / 2)
        let spare = isWhole ? CGSize(width: size.width / 2 + 8, height: size.height / 2 + 4) : leftover
        next.x = min(max(next.x, area.minX + spare.width), area.maxX - spare.width)
        next.y = min(max(next.y, area.minY + spare.height), area.maxY - Self.topRoom - size.height / 2)
        return next
    }

    private func standard() -> PhonePose {
        let area = area(around: NSEvent.mouseLocation)
        return PhonePose(x: area.midX, y: area.midY - Self.topRoom / 2, scale: realScale(), turn: 0)
    }

    private func realScale() -> CGFloat {
        guard let screen = window.screen ?? .main,
              let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return 0.85 }
        let height = CGDisplayScreenSize(number).height
        guard height > 0 else { return 0.85 }
        return shape.heightInMillimeters * screen.frame.height / height / shape.body.height
    }

    private func remember() {
        guard pose.turn == 0 else { return }
        UserDefaults.standard.set([pose.x, pose.y, pose.scale / unit].map(Double.init), forKey: Self.memory)
    }

    private func remembered() -> PhonePose? {
        guard let saved = UserDefaults.standard.array(forKey: Self.memory) as? [Double], saved.count == 3 else { return nil }
        return PhonePose(x: saved[0], y: saved[1], scale: saved[2] * unit, turn: 0)
    }

    private var unit: CGFloat { PhoneModel.standard.shape.outline.height / shape.outline.height }
}

extension PhoneStage {
    private func watchPointer() {
        NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated { self?.followPointer() }
        }
        NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            MainActor.assumeIsolated { self?.followPointer() }
            return event
        }
        followPointer()
    }

    private func watchKeys() {
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            MainActor.assumeIsolated { self?.type(event) } == true ? nil : event
        }
        NotificationCenter.default.addObserver(self, selector: #selector(windowLostKeys), name: NSWindow.didResignKeyNotification, object: window)
    }

    private func type(_ event: NSEvent) -> Bool {
        guard event.window === window else { return false }
        if window.firstResponder is NSText { return TextKeys.edit(event) }
        if isListShown, event.keyCode == Self.escape { hidePhones() }
        let isShortcut = event.type == .keyDown && event.modifierFlags.contains(.command)
        if isShortcut, NSApp.mainMenu?.performKeyEquivalent(with: event) == true { return true }
        if screen.state == .live, !isListShown, guide.step == nil { remote.type(event) }
        return true
    }

    @objc private func windowLostKeys() { remote.stopTyping() }

    private func followPointer() {
        guard NSEvent.pressedMouseButtons == 0 else { return }
        let place = phone.convert(window.convertPoint(fromScreen: NSEvent.mouseLocation), from: nil)
        let isOverPhone = if case .outside = phone.zone(at: place) { false } else { true }
        let isOverBar = isBarShown && bar.frame.insetBy(dx: -8, dy: -12).contains(place)
        let isOverBadge = shots.started != nil && badge.frame.contains(place)
        let hasNotice = remote.state != .ready || remote.isIgnored || sound.isDenied || shots.problem != nil
        let isOverNotice = screen.state == .live && hasNotice && notice.frame.contains(place)
        let isInside = isOverPhone || isOverBar || isOverBadge || isOverNotice
        window.ignoresMouseEvents = !isInside
        let isOurs = isInside && NSWindow.windowNumber(at: NSEvent.mouseLocation, belowWindowWithWindowNumber: 0) == window.windowNumber
        let hasEntered = isOurs && !isNear
        isNear = isOurs
        let isAtTop = isOurs && place.y < inside(CGPoint(x: 0, y: frame(of: pose).maxY)).y + 44
        if isAtTop || hasEntered { showBar() }
        if !isAtTop { hideBar(after: hasEntered ? 1.8 : 0.6) }
    }

    private func showBar() {
        barHiding?.cancel()
        barHiding = nil
        if !isBarShown { isBarShown = true }
    }

    private func hideBar(after delay: Double) {
        guard isBarShown, barHiding == nil else { return }
        barHiding = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            self?.barHiding = nil
            self?.isBarShown = false
        }
    }
}

extension PhoneStage: NSMenuItemValidation {
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(toggleSound):
            item.state = sound.isMuted ? .on : .off
        case #selector(toggleMovie):
            item.title = shots.started == nil ? tr("Nagrywaj ekran") : tr("Zakończ nagrywanie")
            return screen.state == .live
        case #selector(checkForUpdates):
            return !update.isBusy && guide.step == nil
        case #selector(toggleOnTop):
            item.state = staysOnTop ? .on : .off
        case #selector(toggleUpdates):
            item.state = update.isOn ? .on : .off
        case #selector(chooseLanguage):
            item.state = item.representedObject as? Language == AppLanguage.shared.choice ? .on : .off
        case #selector(takePicture):
            return screen.state == .live
        default:
            break
        }
        return true
    }
}

private final class StageHost: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
