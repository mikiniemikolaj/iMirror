import IOBluetooth

final class PhoneLink: NSObject {
    enum Status {
        case notPaired
        case connecting
        case open
        case closed
    }

    var onChange: ((Status) -> Void)?
    private(set) var status = Status.closed

    private static let controlPort = BluetoothL2CAPPSM(kBluetoothL2CAPPSMHIDControl)
    private static let reportPort = BluetoothL2CAPPSM(kBluetoothL2CAPPSMHIDInterrupt)
    private static let patience = 12.0

    private let writer = DispatchQueue(label: "pl.michal.iMirror.link", qos: .userInteractive)
    private var outlet: IOBluetoothL2CAPChannel?
    private var record: IOBluetoothSDPServiceRecord?
    private var phone: IOBluetoothDevice?
    private var control: IOBluetoothL2CAPChannel?
    private var reports: IOBluetoothL2CAPChannel?
    private var attempt = 0

    func publish() {
        guard record == nil else { return }
        record = IOBluetoothSDPServiceRecord.publishedServiceRecord(with: HIDService.record)
    }

    func connect(to address: String?) {
        guard status != .open, status != .connecting else { return }
        guard let address, let phone = IOBluetoothDevice(addressString: address), phone.isPaired() else {
            change(to: .notPaired)
            return
        }
        self.phone = phone
        attempt += 1
        change(to: .connecting)
        if phone.isConnected() {
            open(Self.controlPort)
        } else {
            let result = phone.openConnection(self)
            if result != kIOReturnSuccess { fail("connection", result) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.patience) { [weak self, attempt] in
            guard let self, attempt == self.attempt, status == .connecting else { return }
            fail("no answer")
        }
    }

    private func fail(_ part: String, _ result: IOReturn = kIOReturnTimeout) {
        Journal.shared.note("Bluetooth, \(part): 0x\(String(UInt32(bitPattern: result), radix: 16))")
        close()
    }

    func close() {
        guard let phone else { return }
        writer.async { [self] in outlet = nil }
        for channel in [reports, control] {
            channel?.setDelegate(nil)
            channel?.close()
        }
        reports = nil
        control = nil
        phone.closeConnection()
        self.phone = nil
        change(to: .closed)
    }

    func send(_ report: HIDReport, _ data: Data) {
        writer.async { [self] in
            var bytes = [0xA1, report.rawValue] + data
            outlet?.writeSync(&bytes, length: UInt16(bytes.count))
        }
    }

    func whenSent(_ act: @escaping () -> Void) {
        writer.async(execute: act)
    }

    @objc func connectionComplete(_ device: IOBluetoothDevice, status result: IOReturn) {
        guard status == .connecting, control == nil, device == phone else { return }
        guard result == kIOReturnSuccess, phone?.isConnected() == true else { return fail("connected", result) }
        open(Self.controlPort)
    }

    private func open(_ port: BluetoothL2CAPPSM) {
        var channel: IOBluetoothL2CAPChannel?
        let result = phone?.openL2CAPChannelAsync(&channel, withPSM: port, delegate: self)
        if port == Self.controlPort { control = channel } else { reports = channel }
        if let result, result != kIOReturnSuccess { fail("channel \(port)", result) }
    }

    private func change(to newStatus: Status) {
        status = newStatus
        onChange?(newStatus)
    }

    private func answer(to request: [UInt8]) -> [UInt8]? {
        guard let head = request.first else { return nil }
        switch head >> 4 {
        case 4:
            let report = request.dropFirst().first.flatMap(HIDReport.init) ?? .motion
            return [0xA0 | (head & 3), report.rawValue] + [UInt8](repeating: 0, count: report.length)
        case 5, 7, 9: return [0]
        case 6: return [0xA0, 1]
        case 8: return [0xA0, 0]
        default: return nil
        }
    }
}

extension PhoneLink: IOBluetoothL2CAPChannelDelegate {
    func l2capChannelOpenComplete(_ channel: IOBluetoothL2CAPChannel!, status result: IOReturn) {
        guard status == .connecting else { return }
        guard result == kIOReturnSuccess else { return fail("channel \(channel.psm)", result) }
        if channel === control {
            open(Self.reportPort)
        } else if channel === reports {
            writer.async { [self] in outlet = channel }
            send(.motion, HIDPayload.motion())
            change(to: .open)
        }
    }

    func l2capChannelClosed(_ channel: IOBluetoothL2CAPChannel!) {
        guard channel === control || channel === reports else { return }
        fail("channel \(channel.psm) closed", kIOReturnSuccess)
    }

    func l2capChannelData(_ channel: IOBluetoothL2CAPChannel!, data: UnsafeMutableRawPointer!, length: Int) {
        guard channel === control else { return }
        let request = [UInt8](UnsafeRawBufferPointer(start: data, count: length))
        guard var reply = answer(to: request) else { return }
        writer.async { _ = channel.writeSync(&reply, length: UInt16(reply.count)) }
    }
}
