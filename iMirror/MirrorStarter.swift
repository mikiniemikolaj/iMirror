import AppKit
import Combine
import CoreMedia

@MainActor
final class MirrorStarter: ObservableObject {
    enum State: Equatable {
        case idle
        case learning
        case ignored
        case unseen
        case starting
        case choosing(NearbyReceivers.Company)
        case failed
    }

    private struct Places {
        let button: CGPoint
        let page: Int
        let opening: Double
        let listing: Double
        var rows: [Double]
    }

    private struct Sighting {
        let place: CGPoint
        let time: Double
    }

    @Published private(set) var state = State.idle { didSet { receivers.watch(needsReceivers) } }
    @Published private(set) var isLearned = false
    @Published var isOn = UserDefaults.standard.object(forKey: MirrorStarter.choice) as? Bool ?? true {
        didSet { UserDefaults.standard.set(isOn, forKey: Self.choice) }
    }

    private static let choice = "startsMirroring"
    private static let middle = 0.5
    private static let paces = [1, 1.6]
    private static let pages = 4
    private static let opened: Float = 12
    private static let turned: Float = 11
    private static let still: Float = 0.7
    private static let calm = 0.3
    private static let breath = 0.1
    private static let recovery = 0.4
    private static let lag = 0.05
    private static let stall = 0.6
    private static let tries = 5
    private static let chance = 30.0
    private static let waking = 0.6
    private static let leaving = 1.0
    private static let opening = 1.0
    private static let turning = 0.45
    private static let settling = 0.4
    private static let looking = 0.7
    private static let enough = 0.8
    private static let listing = 1.8
    private static let spare = 0.5
    private static let answer = 6.0
    private static let asking = 20.0
    private static let aboveButton = [13.0, -13]
    private static let belowName = [9.0, 65]
    private static let above = 0.05
    private static let farewells = 4
    private static let knocks = 3
    private static let patience = 4.0

    private let screen: PhoneScreen
    private let remote: PhoneRemote
    private let book: PhoneBook
    private let receivers = NearbyReceivers()
    private var work: Task<Void, Never>?
    private var deadline = Date.distantPast
    private var house: [Float] = []
    private var links: Set<AnyCancellable> = []

    init(screen: PhoneScreen, remote: PhoneRemote, book: PhoneBook) {
        self.screen = screen
        self.remote = remote
        self.book = book
        book.chosen.map { $0?.places != nil }.removeDuplicates().sink { [weak self] in self?.isLearned = $0 && AirPlayReceiver.hasWindow }.store(in: &links)
        screen.$state.combineLatest(remote.$state)
            .debounce(for: .seconds(Self.calm), scheduler: DispatchQueue.main)
            .sink { [weak self] picture, control in self?.follow(picture, control) }
            .store(in: &links)
    }

    var isBusy: Bool { work != nil }
    var isReady: Bool { isOn && isLearned }

    func arm() {
        deadline = Date() + Self.chance
        follow(screen.state, remote.state)
    }

    func stop() {
        work?.cancel()
        work = nil
        deadline = .distantPast
        state = .idle
    }

    func forget() {
        stop()
        places = nil
    }

    func start() {
        guard AirPlayReceiver.hasWindow, var places, remote.state == .ready, screen.state == .none else { return }
        house = []
        run(.starting) { [self] in
            remote.wakePhone()
            try await pause(Self.waking)
            var isFound = false, tries = 0, misses = 0
            while !isFound, tries < Self.tries, misses < Self.paces.count {
                tries += 1
                let isOnTime = try await open(places, at: tries > 1 ? Self.paces[1] : 1)
                Journal.shared.note("try \(tries): on time \(isOnTime), other receivers \(receivers.company), picture \(hasPicture)")
                guard isOnTime else { continue }
                misses += 1
                guard hasPicture || receivers.company == .none else {
                    try await ask()
                    isFound = hasPicture
                    if receivers.company == .none { misses -= 1 }
                    continue
                }
                for row in places.rows where !isFound {
                    if !hasPicture { remote.tap(at: CGPoint(x: Self.middle, y: row)) }
                    isFound = try await wait(Self.answer) { self.hasPicture }
                    if isFound { places.rows = [row] }
                }
            }
            let isLive = isFound ? try await wait(6) { self.screen.state == .live } : false
            if isLive { self.places = places }
            if isFound { try await pause(Self.waking) }
            try await closeControls()
            return isLive ? .idle : .failed
        }
    }

    func learn() {
        guard AirPlayReceiver.hasWindow, remote.state == .ready, screen.state == .live else { return }
        run(.learning) { [self] in
            guard try await hasPointer() else { return .ignored }
            var page = 0, searches = 0, button: Sighting?
            for pace in Self.paces + Self.paces.suffix(1) where button == nil && searches < Self.paces.count {
                try await goHome(at: pace)
                house = glance
                let time = try await change(by: Self.opened) { self.remote.openControls(at: pace) }
                Journal.shared.note("learning: controls \(time.map { "opened after \($0.formatted(.number.precision(.fractionLength(1)))) s" } ?? "did not open")")
                guard let opening = time else { continue }
                page = 0
                for _ in 1..<Self.pages {
                    guard try await turn(isForward: false) else { break }
                }
                while page < Self.pages {
                    button = try await find(Self.looking) { PhoneReader.mirroringButton(in: $0) }.map { Sighting(place: $0.place, time: opening) }
                    guard button == nil, try await turn(isForward: true) else { break }
                    page += 1
                }
                searches += 1
            }
            guard let button else {
                Journal.shared.note("learning: no button on \(page + 1) pages")
                try await closeControls()
                return .unseen
            }
            let known = await names()
            let first = try await list(under: button.place, besides: known)
            if first != nil { try await pause(Self.opening) }
            let last = first == nil ? nil : try await find(2) { Self.row(in: $0, besides: known) }
            try await closeControls()
            Journal.shared.note("learning: button on page \(page + 1), list \(first != nil), name \(last != nil)")
            guard let first, let last else { return .unseen }
            let isAbove = last.place.y < button.place.y - Self.above, height = screen.shape.screen.height
            let rows = isAbove ? Self.aboveButton.map { button.place.y + $0 / height } : Self.belowName.map { last.place.y + $0 / height }
            places = Places(button: button.place, page: page, opening: button.time, listing: first.time, rows: rows)
            return .idle
        }
    }

    private func follow(_ picture: PictureStatus, _ control: PhoneRemote.State) {
        if picture == .live {
            deadline = .distantPast
            if state == .failed { state = .idle }
        }
        guard isOn, isLearned, Date() < deadline, picture == .none, control == .ready, !screen.hasCable, !hasPicture else { return }
        deadline = .distantPast
        start()
    }

    private func run(_ state: State, _ act: @escaping () async throws -> State) {
        guard work == nil else { return }
        self.state = state
        work = Task { [weak self] in
            guard let end = try? await act(), let self, !Task.isCancelled else { return }
            work = nil
            self.state = end
        }
    }

    private func hasPointer() async throws -> Bool {
        let begun = Date()
        remote.wave()
        try await pause(Self.calm)
        for _ in 1...3 {
            remote.wave()
            if try await wait(Self.leaving, until: { self.remote.hasAnswered(since: begun) }) { return true }
        }
        return false
    }

    private func goHome(at pace: Double) async throws {
        remote.push(.home)
        try await rest(Self.leaving * pace)
    }

    private func open(_ places: Places, at pace: Double) async throws -> Bool {
        try await goHome(at: pace)
        var back = pace > 1 ? Self.pages : Self.pages - 1, spare = Self.spare
        while remote.isGreeting {
            remote.openControls(at: pace)
            try await rest(Self.opening)
            (back, spare) = (0, 0)
        }
        remote.openControls(at: pace)
        guard try await rest(max(Self.opening, places.opening + spare) * pace) else { return false }
        for turn in 0..<back + places.page {
            remote.turnControls(isForward: turn >= back)
            guard try await rest(Self.turning * pace) else { return false }
        }
        try await pause(Self.settling * pace)
        remote.tap(at: places.button)
        return try await rest(max(Self.listing, places.listing + Self.spare) * pace)
    }

    private func ask() async throws {
        let end = Date() + Self.asking
        while !hasPicture, receivers.company != .none, Date() < end {
            let question = State.choosing(receivers.company)
            if state != question { state = question }
            try await pause(0.1)
        }
        state = .starting
    }

    private func turn(isForward: Bool) async throws -> Bool {
        try await change(by: Self.turned) { self.remote.turnControls(isForward: isForward) } != nil
    }

    private func change(by amount: Float, _ act: () -> Void) async throws -> Double? {
        let begun = Date(), before = glance
        act()
        try await rest(Self.settling)
        var last = glance
        while -begun.timeIntervalSinceNow < Self.listing {
            try await pause(0.1)
            let now = glance
            if PhoneReader.difference(last, now) < Self.still, PhoneReader.difference(before, now) > amount { return -begun.timeIntervalSinceNow }
            last = now
            if amount < Self.opened, -begun.timeIntervalSinceNow > Self.enough { return nil }
        }
        return nil
    }

    private var glance: [Float] { screen.frame.map(PhoneReader.glance) ?? [] }

    private func closeControls() async throws {
        for count in 1...Self.farewells {
            let before = glance
            remote.push(.home)
            guard try await rest(Self.leaving) else { continue }
            guard screen.state == .live else {
                if count > 1 { return }
                continue
            }
            let isDone = house.isEmpty ? PhoneReader.difference(before, glance) > Self.opened : PhoneReader.difference(house, glance) < Self.opened
            if isDone, await !seesControls() { return }
        }
    }

    private func list(under button: CGPoint, besides known: [CGPoint]) async throws -> Sighting? {
        for _ in 1...Self.knocks {
            let before = glance
            remote.tap(at: button)
            if let row = try await find(Self.patience, { Self.row(in: $0, besides: known) }) { return row }
            guard PhoneReader.difference(before, glance) > Self.still else { continue }
            return try await find(Self.patience) { Self.row(in: $0, besides: known) }.map { Sighting(place: $0.place, time: $0.time + Self.patience) }
        }
        return nil
    }

    private func names() async -> [CGPoint] {
        guard let frame = screen.frame, let name = Host.current().localizedName else { return [] }
        return await Task.detached { PhoneReader.places(of: name, in: frame) }.value
    }

    private func seesControls() async -> Bool {
        guard let frame = screen.frame else { return false }
        return await Task.detached { PhoneReader.mirroringButton(in: frame) != nil || Self.row(in: frame) != nil }.value
    }

    private var needsReceivers: Bool {
        switch state {
        case .learning, .starting, .choosing: true
        case .idle, .ignored, .unseen, .failed: false
        }
    }

    private var hasPicture: Bool {
        if screen.state == .none { screen.look() }
        return screen.state != .none
    }

    @discardableResult
    private func rest(_ time: Double) async throws -> Bool {
        let end = Date() + time, late = await remote.finish()
        try await pause(max(end.timeIntervalSinceNow, late < Self.lag ? Self.breath : Self.recovery))
        return late < Self.stall
    }

    private func pause(_ time: Double) async throws {
        try await Task.sleep(for: .seconds(time))
    }

    private func wait(_ time: Double, until isDone: () -> Bool) async throws -> Bool {
        let end = Date() + time
        while !isDone() {
            guard Date() < end else { return false }
            try await pause(0.1)
        }
        return true
    }

    private func find(_ limit: Double, _ look: @escaping @Sendable (CMSampleBuffer) -> CGPoint?) async throws -> Sighting? {
        let begun = Date()
        var last: Sighting?
        while -begun.timeIntervalSinceNow < limit {
            let time = -begun.timeIntervalSinceNow
            guard let frame = screen.frame, let place = await Task.detached(operation: { look(frame) }).value else {
                last = nil
                try await pause(0.1)
                continue
            }
            if let last, hypot(place.x - last.place.x, place.y - last.place.y) < 0.01 { return last }
            last = Sighting(place: place, time: time)
            try await pause(0.1)
        }
        return nil
    }

    nonisolated private static func row(in frame: CMSampleBuffer, besides known: [CGPoint] = []) -> CGPoint? {
        Host.current().localizedName.flatMap { PhoneReader.place(of: $0, besides: known, in: frame) }
    }

    private var places: Places? {
        get {
            guard let saved = book.phone?.places, saved.count > 5 else { return nil }
            return Places(button: CGPoint(x: saved[0], y: saved[1]), page: Int(saved[2]), opening: saved[3], listing: saved[4], rows: Array(saved[5...]))
        }
        set { book.change { $0.places = newValue.map { [$0.button.x, $0.button.y, Double($0.page), $0.opening, $0.listing] + $0.rows } } }
    }
}
