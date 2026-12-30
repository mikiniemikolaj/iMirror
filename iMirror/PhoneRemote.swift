import AppKit
import CoreBluetooth

final class PhoneRemote: NSObject, ObservableObject {
    enum State {
        case off
        case askingForBluetooth
        case bluetoothDenied
        case bluetoothOff
        case notPaired
        case connecting
        case ready
    }

    @Published private(set) var state = State.off
    @Published private(set) var isIgnored = false
    @Published private(set) var isAway = false
    var onAnswer: (() -> Void)?
    var address: String? {
        didSet {
            guard address != oldValue, isOn else { return }
            keys.release()
            link.close()
            failures = 0
            isAway = false
            connect()
        }
    }

    private static let greeting = 4.0
    private static let rest = 0.05
    private static let beat = 0.04
    private static let press = 0.25
    private static let tapping = 0.08
    private static let power: UInt16 = 0x30
    private static let homeButton: UInt16 = 0x223
    private static let again = 0.2
    private static let shift: UInt8 = 0x02

    private let link = PhoneLink()
    private lazy var touch = PhoneTouch(link: link)
    private lazy var swipe = PhoneSwipe(touch: touch)
    private lazy var keys = PhoneKeys(link: link)
    private var echo: PhoneEcho?
    private var hovering: DispatchWorkItem?
    private var bluetooth: CBCentralManager?
    private var retry: Timer?
    private var failures = 0
    private var openedAt = Date.distantPast
    private var isOn = false
    private var isWaving = false
    private var hasHomeButton = false

    func watch(_ screen: PhoneScreen) {
        echo = PhoneEcho(screen: screen) { [weak self] isSilent in
            guard let self else { return }
            let isIgnored = isSilent && !isGreeting
            if self.isIgnored != isIgnored { self.isIgnored = isIgnored }
        }
        echo?.onAnswer = { [weak self] in self?.onAnswer?() }
    }

    var isGreeting: Bool { -openedAt.timeIntervalSinceNow < Self.greeting }

    func start() {
        guard !isOn else { return }
        isOn = true
        link.onChange = { [weak self] in self?.follow($0) }
        state = .askingForBluetooth
        if let bluetooth { return centralManagerDidUpdateState(bluetooth) }
        bluetooth = CBCentralManager(delegate: self, queue: .main)
    }

    func stop() {
        isOn = false
        retry?.invalidate()
        keys.release()
        link.close()
        isAway = false
        state = .off
    }

    func connect() {
        retry?.invalidate()
        guard isOn, bluetooth?.state == .poweredOn else { return }
        link.connect(to: address)
    }

    func hover(at point: CGPoint) {
        hovering?.cancel()
        guard state == .ready else { return }
        let work = DispatchWorkItem { [touch, echo] in
            echo?.follow(point)
            touch.hover(at: point)
        }
        hovering = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.rest, execute: work)
    }

    func wave() {
        isWaving.toggle()
        hover(at: CGPoint(x: isWaving ? 0.3 : 0.7, y: 0.5))
    }

    func hasAnswered(since date: Date) -> Bool {
        state == .ready && (echo?.heardAt ?? .distantPast) > date
    }

    func press(at point: CGPoint) {
        hovering?.cancel()
        echo?.follow(point)
        touch.press(at: point)
    }

    func drag(to point: CGPoint) {
        echo?.follow(nil)
        touch.drag(to: point)
    }

    func release() {
        touch.release()
    }

    func scroll(_ event: NSEvent, from point: CGPoint, by delta: CGVector) {
        hovering?.cancel()
        guard state == .ready else { return }
        echo?.follow(nil)
        swipe.follow(event, from: point, by: delta)
    }

    func type(_ event: NSEvent) {
        guard state == .ready else { return }
        keys.follow(event)
    }

    func stopTyping() {
        keys.release()
    }

    func fit(_ shape: PhoneShape, isWide: Bool) {
        let size = isWide ? CGSize(width: shape.screen.height, height: shape.screen.width) : shape.screen
        hasHomeButton = shape.hasHomeButton
        touch.fit(size)
        swipe.fit(size, hasHomeButton: hasHomeButton)
    }

    func push(_ button: PhoneButton) {
        guard state == .ready else { return }
        hovering?.cancel()
        echo?.follow(nil)
        switch button {
        case .home where hasHomeButton: hold(Self.homeButton, for: Self.tapping)
        case .apps where hasHomeButton: [0, Self.again].forEach { hold(Self.homeButton, for: Self.tapping, after: $0) }
        case .home: swipe.goHome()
        case .apps: swipe.showApps()
        case .lock: hold(Self.power)
        }
    }

    func tap(at point: CGPoint) {
        guard state == .ready else { return }
        press(at: point)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.tapping) { [weak self] in self?.release() }
    }

    func openControls(at pace: Double) {
        guard state == .ready else { return }
        hovering?.cancel()
        echo?.follow(nil)
        swipe.openControls(at: pace)
    }

    func turnControls(isForward: Bool) {
        guard state == .ready else { return }
        swipe.turnControls(isForward: isForward)
    }

    func finish() async -> Double {
        await withCheckedContinuation { done in touch.whenDone { done.resume(returning: $0) } }
    }

    func wakePhone() {
        guard state == .ready else { return }
        link.send(.keyboard, HIDPayload.keyboard(modifiers: Self.shift))
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.tapping) { [link] in link.send(.keyboard, HIDPayload.keyboard()) }
    }

    private func hold(_ usage: UInt16, for press: Double = PhoneRemote.press, after delay: Double = 0) {
        let down = HIDPayload.media(usage), up = HIDPayload.media()
        for (time, data) in [(0, down), (Self.beat, down), (press, up), (press + Self.beat, up)] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay + time) { [link] in link.send(.media, data) }
        }
    }

    private func follow(_ status: PhoneLink.Status) {
        guard isOn else { return forget() }
        switch status {
        case .connecting:
            state = .connecting
        case .open:
            failures = 0
            isAway = false
            openedAt = Date()
            state = .ready
        case .closed:
            forget()
            if state == .connecting { isAway = true }
            state = .connecting
            connectLater()
        case .notPaired:
            state = .notPaired
            connectLater()
        }
    }

    private func forget() {
        touch.forget()
        keys.forget()
        echo?.forget()
    }

    private func connectLater() {
        guard isOn, bluetooth?.state == .poweredOn else { return }
        retry?.invalidate()
        retry = .scheduledTimer(withTimeInterval: min(2 * pow(2, Double(failures)), 60), repeats: false) { [weak self] _ in
            self?.connect()
        }
        failures += 1
    }
}

extension PhoneRemote: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard isOn else { return }
        switch central.state {
        case .poweredOn:
            link.publish()
            failures = 0
            connect()
        case .unauthorized:
            state = .bluetoothDenied
        case .poweredOff:
            link.close()
            state = .bluetoothOff
        default:
            break
        }
    }
}
