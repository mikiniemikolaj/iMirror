import AppKit

final class PhoneKeys {
    private static let beat = 0.03

    private let link: PhoneLink
    private let queue = DispatchQueue(label: "pl.michal.iMirror.keys", qos: .userInteractive)
    private var held: [UInt8] = []
    private var waiting: [Data] = []
    private var last = HIDPayload.keyboard()
    private var sentAt = 0.0
    private var isWaiting = false
    private var mustRepeat = false

    init(link: PhoneLink) {
        self.link = link
    }

    func follow(_ event: NSEvent) {
        guard !event.isARepeat, let key = HIDKey.usage(for: event.keyCode) else { return }
        held.removeAll { $0 == key }
        if event.type == .keyDown { held.append(key) }
        add(HIDPayload.keyboard(Array(held.suffix(6)), modifiers: held.isEmpty ? 0 : Self.modifiers(of: event)))
    }

    func strike(_ key: UInt8, modifiers: UInt8 = 0) {
        release()
        add(HIDPayload.keyboard([key], modifiers: modifiers))
        add(HIDPayload.keyboard())
    }

    func release() {
        guard !held.isEmpty else { return }
        held = []
        add(HIDPayload.keyboard())
    }

    func forget() {
        held = []
        queue.async { [self] in
            waiting = []
            mustRepeat = false
            last = HIDPayload.keyboard()
        }
    }

    private func add(_ state: Data) {
        queue.async { [self] in
            guard state != waiting.last ?? last else { return }
            waiting.append(state)
            run()
        }
    }

    private func run() {
        guard !isWaiting, !waiting.isEmpty || mustRepeat else { return }
        let delay = sentAt + Self.beat - ProcessInfo.processInfo.systemUptime
        guard delay <= 0 else {
            isWaiting = true
            return queue.asyncAfter(deadline: .now() + delay) { [self] in
                isWaiting = false
                run()
            }
        }
        mustRepeat = !waiting.isEmpty
        if mustRepeat { last = waiting.removeFirst() }
        link.send(.keyboard, last)
        sentAt = ProcessInfo.processInfo.systemUptime
        run()
    }

    private static func modifiers(of event: NSEvent) -> UInt8 {
        var flags = event.modifierFlags
        let isLetter = event.charactersIgnoringModifiers?.first?.isLetter == true
        if flags.contains(.capsLock), isLetter { flags.formSymmetricDifference(.shift) }
        let bits: [(NSEvent.ModifierFlags, UInt8)] = [(.control, 1), (.shift, 2), (.option, 4), (.command, 8)]
        return bits.reduce(0) { flags.contains($1.0) ? $0 | $1.1 : $0 }
    }
}
