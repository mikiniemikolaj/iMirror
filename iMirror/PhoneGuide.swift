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

    private static let memory = "isGuideDone"
    private static let place = "guideStep"
    private static let offers: [Step: String] = [.starting: "hasOfferedStarting"]

    private let screen: PhoneScreen
    private let remote: PhoneRemote
    private let starter: MirrorStarter
    private var links: Set<AnyCancellable> = []
    private var watch: Timer?
    private var arrived = Date()

    init(screen: PhoneScreen, remote: PhoneRemote, starter: MirrorStarter) {
        self.screen = screen
        self.remote = remote
        self.starter = starter
        screen.$state.combineLatest(remote.$state)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] picture, control in self?.follow(isReady: picture == .live && control == .ready) }
            .store(in: &links)
    }

    var needsBluetooth: Bool { step != .welcome }

    func begin(at step: Step = .welcome) {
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

    private func offer(_ step: Step) {
        guard let name = Self.offers[step], !UserDefaults.standard.bool(forKey: name), !isDone(step) else { return }
        begin(at: step)
    }

    func learn() { starter.learn() }

    func learnAgain() {
        starter.forget()
        begin(at: .starting)
    }

    func next() {
        guard let step, let following = Step(rawValue: step.rawValue + 1) else { return end() }
        go(to: following)
    }

    func back() {
        guard let step, let previous = Step(rawValue: step.rawValue - 1) else { return }
        go(to: previous)
    }

    func end() {
        watch?.invalidate()
        UserDefaults.standard.set(true, forKey: Self.memory)
        UserDefaults.standard.removeObject(forKey: Self.place)
        step = nil
    }

    func isDone(_ step: Step) -> Bool {
        switch step {
        case .welcome: false
        case .bluetooth: CBManager.authorization == .allowedAlways
        case .pairing: remote.state == .connecting || remote.state == .ready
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
        UserDefaults.standard.set(step.rawValue, forKey: Self.place)
        if step == .recording, !isDone(step) { CGRequestScreenCaptureAccess() }
        if let name = Self.offers[step] { UserDefaults.standard.set(true, forKey: name) }
        if step == .starting, !isDone(step) { PhoneReader.prepare() }
    }

    private func advance() {
        if step == .pointer, screen.state == .live { remote.wave() }
        guard let step, step != .ready, isDone(step), -arrived.timeIntervalSinceNow > 1.2 else { return }
        next()
    }

    private func follow(isReady: Bool) {
        guard isReady, step == nil else { return }
        UserDefaults.standard.set(true, forKey: Self.memory)
        offer(.starting)
    }
}
