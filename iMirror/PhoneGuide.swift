import AppKit
import Combine
import CoreBluetooth

@MainActor
final class PhoneGuide: ObservableObject {
    enum Step: Int, CaseIterable {
        case welcome
        case bluetooth
        case pairing
        case pointer
        case recording
        case mirroring
        case starting
        case shortcuts
        case ready
    }

    @Published private(set) var step: Step?
    @Published private(set) var steps = PhoneGuide.all
    @Published private(set) var isAdding = false
    @Published private(set) var isMacMissing = false
    @Published private(set) var names = SettingNames.phone { didSet { SettingNames.phone = names } }
    @Published private var isPairing = false

    var onChoose: ((Phone.ID) -> Void)?

    private static let memory = "isGuideDone"
    private static let place = "guideStep"
    private static let once: [Step] = [.bluetooth, .recording]
    private static let all = Step.allCases.filter { AirPlayReceiver.hasWindow || $0 != .recording && $0 != .starting }
    private static let rest = 2.0

    private let screen: PhoneScreen
    private let remote: PhoneRemote
    private let starter: MirrorStarter
    private let book: PhoneBook
    private var links: Set<AnyCancellable> = []
    private var watch: Timer?
    private var arrived = Date()
    private var looked = Date.distantPast
    private var known: [PhoneFinder.Found]?

    init(screen: PhoneScreen, remote: PhoneRemote, starter: MirrorStarter, book: PhoneBook) {
        self.screen = screen
        self.remote = remote
        self.starter = starter
        self.book = book
        screen.$state.combineLatest(remote.$state)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] picture, control in self?.follow(isReady: picture == .live && control == .ready) }
            .store(in: &links)
        book.$others.receive(on: DispatchQueue.main).sink { [weak self] in self?.notice($0) }.store(in: &links)
    }

    var needsBluetooth: Bool { step != .welcome }
    var canSwitchNames: Bool { names.isPolish || AppLanguage.shared.current == .polish || AppLanguage.shared.knowsPolish }

    func begin(at step: Step = .welcome) {
        isAdding = false
        steps = Self.all
        open(at: step)
    }

    var choices: [PhoneFinder.Found] { step == .pairing && !isPairing && !isDone(.pairing) ? book.others : [] }

    func add() {
        steps = Self.all.filter { $0 != .welcome && !(Self.once.contains($0) && isDone($0)) }
        isAdding = true
        isPairing = false
        known = nil
        open(at: isDone(.bluetooth) ? .pairing : .bluetooth)
        Task {
            await book.look()
            known = book.others
        }
    }

    func add(_ found: PhoneFinder.Found) {
        add()
        take(found)
        if step != .bluetooth { go(to: .pointer) }
    }

    func take(_ found: PhoneFinder.Found) {
        isAdding = false
        onChoose?(book.add(found))
    }

    func pairAnother() { isPairing = true }
    func missMac() { isMacMissing = true }
    func switchNames() { names = names.other }

    private func open(at step: Step) {
        go(to: step)
        watch?.invalidate()
        watch = .scheduledTimer(withTimeInterval: 0.7, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.advance() }
        }
    }

    func beginIfNew() {
        guard step == nil else { return }
        let last = (UserDefaults.standard.object(forKey: Self.place) as? Int).flatMap(Step.init)
        if let last, !isDone(last) { return begin(at: last) }
        guard !UserDefaults.standard.bool(forKey: Self.memory) else { return }
        if let last { begin(at: last) } else if CBManager.authorization == .notDetermined { begin() }
    }

    func learn() { starter.learn() }

    func learnAgain() {
        starter.forget()
        begin(at: .starting)
    }

    func next() {
        guard let place = steps.firstIndex(where: { $0 == step }), place + 1 < steps.count else { return end() }
        go(to: steps[place + 1])
    }

    func back() {
        guard let place = steps.firstIndex(where: { $0 == step }), place > 0 else { return end() }
        go(to: steps[place - 1])
    }

    func end() {
        watch?.invalidate()
        UserDefaults.standard.set(true, forKey: Self.memory)
        UserDefaults.standard.removeObject(forKey: Self.place)
        isAdding = false
        step = nil
    }

    func isDone(_ step: Step) -> Bool {
        switch step {
        case .welcome: false
        case .bluetooth: CBManager.authorization == .allowedAlways
        case .pairing: !isAdding && (remote.state == .connecting || remote.state == .ready)
        case .pointer: remote.hasAnswered(since: arrived)
        case .recording: CGPreflightScreenCaptureAccess()
        case .mirroring: screen.state == .live
        case .starting: starter.isLearned
        case .shortcuts: false
        case .ready: true
        }
    }

    private func go(to step: Step) {
        self.step = step
        arrived = Date()
        isMacMissing = false
        UserDefaults.standard.set(step.rawValue, forKey: Self.place)
        if step == .recording, !isDone(step) { CGRequestScreenCaptureAccess() }
        guard step == .starting else { return }
        book.change { $0.knowsStarting = true }
        if !isDone(step) { PhoneReader.prepare() }
    }

    private func advance() {
        if step == .pointer, screen.state == .live { remote.wave() }
        if step == .pairing, !isDone(.pairing), -looked.timeIntervalSinceNow > Self.rest {
            looked = Date()
            Task { await book.look() }
        }
        guard let step, step != .ready, isDone(step), -arrived.timeIntervalSinceNow > 1.2 else { return }
        next()
    }

    private func notice(_ others: [PhoneFinder.Found]) {
        guard step == .pairing, isAdding, let known, let new = others.first(where: { !known.contains($0) }) else { return }
        take(new)
    }

    private func follow(isReady: Bool) {
        guard isReady, step == nil else { return }
        UserDefaults.standard.set(true, forKey: Self.memory)
        if Self.all.contains(.starting), book.phone != nil, book.phone?.knowsStarting != true, !isDone(.starting) { begin(at: .starting) }
    }
}
