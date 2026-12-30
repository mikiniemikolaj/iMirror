import AppKit
import CoreBluetooth

final class PhoneRemote: NSObject, ObservableObject {
    enum State {
        case askingForBluetooth
        case bluetoothDenied
        case bluetoothOff
        case notPaired
        case connecting
        case ready
    }

    @Published private(set) var state = State.askingForBluetooth

    private static let rest = 0.05
    private static let beat = 0.04
    private static let press = 0.25
    private static let power: UInt16 = 0x30

    private let link = PhoneLink()
    private lazy var touch = PhoneTouch(link: link)
    private lazy var swipe = PhoneSwipe(touch: touch)
    private lazy var keys = PhoneKeys(link: link)
    private var hovering: DispatchWorkItem?
    private var bluetooth: CBCentralManager?
    private var retry: Timer?
    private var failures = 0

    func start() {
        link.onChange = { [weak self] in self?.follow($0) }
        bluetooth = CBCentralManager(delegate: self, queue: .main)
    }

    func stop() {
        retry?.invalidate()
        link.close()
    }

    func connect() {
        retry?.invalidate()
        guard bluetooth?.state == .poweredOn else { return }
        DispatchQueue.global(qos: .userInitiated).async { [link] in
            let address = PhoneFinder.address()
            DispatchQueue.main.async { link.connect(to: address) }
        }
    }

    func hover(at point: CGPoint) {
        hovering?.cancel()
        guard state == .ready else { return }
        let work = DispatchWorkItem { [touch] in touch.hover(at: point) }
        hovering = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.rest, execute: work)
    }

    func press(at point: CGPoint) {
        hovering?.cancel()
        touch.press(at: point)
    }

    func drag(to point: CGPoint) {
        touch.drag(to: point)
    }

    func release() {
        touch.release()
    }

    func scroll(_ event: NSEvent, from point: CGPoint, by delta: CGVector) {
        hovering?.cancel()
        guard state == .ready else { return }
        swipe.follow(event, from: point, by: delta)
    }

    func type(_ event: NSEvent) {
        guard state == .ready else { return }
        keys.follow(event)
    }

    func stopTyping() {
        keys.release()
    }

    func turn(isWide: Bool) {
        touch.turn(isWide: isWide)
        swipe.turn(isWide: isWide)
    }

    func push(_ button: PhoneButton) {
        guard state == .ready else { return }
        hovering?.cancel()
        switch button {
        case .home: swipe.goHome()
        case .apps: swipe.showApps()
        case .lock: hold(Self.power)
        }
    }

    private func hold(_ usage: UInt16) {
        let down = HIDPayload.media(usage), up = HIDPayload.media()
        for (time, data) in [(0, down), (Self.beat, down), (Self.press, up), (Self.press + Self.beat, up)] {
            DispatchQueue.main.asyncAfter(deadline: .now() + time) { [link] in link.send(.media, data) }
        }
    }

    private func follow(_ status: PhoneLink.Status) {
        switch status {
        case .connecting:
            state = .connecting
        case .open:
            failures = 0
            state = .ready
        case .closed:
            touch.forget()
            keys.forget()
            state = .connecting
            connectLater()
        case .notPaired:
            state = .notPaired
            connectLater()
        }
    }

    private func connectLater() {
        guard bluetooth?.state == .poweredOn else { return }
        retry?.invalidate()
        retry = .scheduledTimer(withTimeInterval: min(2 * pow(2, Double(failures)), 60), repeats: false) { [weak self] _ in
            self?.connect()
        }
        failures += 1
    }
}

extension PhoneRemote: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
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
