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

    private let link = PhoneLink()
    private lazy var touch = PhoneTouch(link: link)
    private lazy var swipe = PhoneSwipe(touch: touch)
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

    func turn(isWide: Bool) {
        touch.turn(isWide: isWide)
        swipe.turn(isWide: isWide)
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
