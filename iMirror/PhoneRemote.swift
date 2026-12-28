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

    private static let settle = 0.1
    private static let hold = 0.12
    private static let pause = 0.25

    private let link = PhoneLink()
    private var bluetooth: CBCentralManager?
    private var retry: Timer?
    private var failures = 0
    private var nextTap = DispatchTime.now()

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

    func move(to point: CGPoint) {
        link.send(.position, HIDPayload.position(point))
    }

    func tap(at point: CGPoint) {
        let start = max(.now(), nextTap)
        nextTap = start + Self.settle + Self.hold + Self.pause
        DispatchQueue.main.asyncAfter(deadline: start) { [self] in move(to: point) }
        DispatchQueue.main.asyncAfter(deadline: start + Self.settle) { [link] in
            link.send(.motion, HIDPayload.motion(buttons: 1))
        }
        DispatchQueue.main.asyncAfter(deadline: start + Self.settle + Self.hold) { [link] in
            link.send(.motion, HIDPayload.motion())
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
