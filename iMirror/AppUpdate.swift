import AppKit

@MainActor
final class AppUpdate: ObservableObject {
    enum Problem: Error {
        case search
        case offline
        case damaged
        case foreign
        case needsNewerSystem
        case locked
    }

    enum State: Equatable {
        case idle
        case checking
        case current
        case available
        case loading
        case waiting
        case installing
        case installed
        case failed(Problem)
    }

    enum Action {
        case install
        case again
        case page
    }

    @Published private(set) var state = State.idle
    @Published private(set) var release: AppRelease?
    @Published private(set) var isShown = false
    @Published var isOn = UserDefaults.standard.object(forKey: AppUpdate.choice) as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(isOn, forKey: Self.choice)
            start()
        }
    }

    var isMovieOn: () -> Bool = { false }
    var isWindowOpen: () -> Bool = { true }

    private static let choice = "checksForUpdates"
    private static let lastVersion = "lastVersion"
    private static let onlyPolish = ["1.0", "1.0.1"]
    private static let hiddenVersion = "hiddenVersion"
    private static let hiddenAt = "hiddenAt"
    private static let pause = Duration.seconds(15 * 60)
    private static let retry = Duration.seconds(60)
    private static let rest = 5 * 60.0
    private static let reading = Duration.seconds(5)
    private static let silence = 24 * 3600.0

    private let installer = AppInstaller()
    private var search: Task<Void, Never>?
    private var lookedAt = Date.distantPast
    private var hiding: Task<Void, Never>?

    let version = AppVersion.current?.description ?? ""

    var isBusy: Bool { [.checking, .loading, .waiting, .installing].contains(state) }

    var action: Action? {
        switch state {
        case .available: installer.canInstall ? .install : .page
        case .failed(.offline), .failed(.damaged): .again
        case .failed(.locked): .page
        default: nil
        }
    }

    func start() {
        greet()
        watch()
    }

    func refresh() {
        guard isOn, -lookedAt.timeIntervalSinceNow > Self.rest else { return }
        watch()
    }

    func check() {
        guard !isBusy else { return }
        state = .checking
        show()
        Task {
            do {
                release = try await newest()
                state = release == nil ? .current : .available
            } catch {
                state = release == nil ? .failed(.search) : .available
            }
            show(briefly: release == nil)
        }
    }

    func act() {
        switch action {
        case .install, .again: install()
        case .page: if let release { NSWorkspace.shared.open(release.page) }
        case nil: break
        }
    }

    func hide() {
        hiding?.cancel()
        isShown = false
        guard let release else { return }
        UserDefaults.standard.set(release.version.description, forKey: Self.hiddenVersion)
        UserDefaults.standard.set(Date(), forKey: Self.hiddenAt)
    }

    private func install() {
        guard let release else { return }
        state = .loading
        show()
        Task {
            do {
                let image = try await release.download()
                while isMovieOn() {
                    state = .waiting
                    try await Task.sleep(for: .seconds(1))
                }
                state = .installing
                try await installer.install(image, of: release)
                try installer.reopen(quietly: !isWindowOpen())
                NSApp.perform(#selector(NSApplication.terminate), with: nil, afterDelay: 0)
            } catch {
                Journal.shared.note("update", error)
                state = .failed(error as? Problem ?? (error is URLError ? .offline : .locked))
            }
        }
    }

    private func watch() {
        search?.cancel()
        guard isOn else { return }
        search = Task { [weak self] in
            while !Task.isCancelled, let pause = await self?.look() {
                try? await Task.sleep(for: pause)
            }
        }
    }

    private func look() async -> Duration {
        guard !isBusy else { return Self.pause }
        lookedAt = Date()
        do {
            let newest = try await newest()
            guard !isBusy else { return Self.pause }
            release = newest
            if let newest {
                state = .available
                if !isSilent(about: newest) { show() }
            } else if state == .available {
                state = .idle
                isShown = false
            }
            return Self.pause
        } catch URLError.badServerResponse, URLError.cannotParseResponse {
            return Self.pause
        } catch {
            return Self.retry
        }
    }

    private func newest() async throws -> AppRelease? {
        let latest = try await AppRelease.latest()
        return latest?.isNewer == true ? latest : nil
    }

    private func isSilent(about release: AppRelease) -> Bool {
        let defaults = UserDefaults.standard, hidden = defaults.object(forKey: Self.hiddenAt) as? Date ?? .distantPast
        return defaults.string(forKey: Self.hiddenVersion) == release.version.description && -hidden.timeIntervalSinceNow < Self.silence
    }

    private func greet() {
        let last = UserDefaults.standard.string(forKey: Self.lastVersion)
        guard last != version else { return }
        UserDefaults.standard.set(version, forKey: Self.lastVersion)
        guard let last else { return }
        if Self.onlyPolish.contains(last) { AppLanguage.shared.keepPolish() }
        state = .installed
        show(briefly: true)
    }

    private func show(briefly isBrief: Bool = false) {
        hiding?.cancel()
        isShown = true
        guard isBrief else { return }
        hiding = Task { [weak self] in
            try? await Task.sleep(for: Self.reading)
            if !Task.isCancelled { self?.isShown = false }
        }
    }
}
