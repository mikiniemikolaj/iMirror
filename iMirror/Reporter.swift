import AppKit
import AVFoundation
import CoreBluetooth

@MainActor
final class Reporter: ObservableObject {
    enum State {
        case writing
        case sending
        case sent
        case failed
    }

    @Published var problem = ""
    @Published var contact = ""
    @Published var includesDetails = true
    @Published private(set) var details = ""
    @Published private(set) var state = State.writing
    @Published private(set) var crash: CrashReport?
    @Published private(set) var isShown = false
    @Published private(set) var isOpen = false

    var facts: () -> [String] = { [] }
    var secrets: () -> [String] = { [] }

    static let farewell = "closed"

    private static let memory = "crashSeenAt"
    private static let delay = Duration.seconds(30)
    private static let lines = 80
    private static let address = #/([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}/#

    private lazy var window = ReportWindow(reporter: self)

    var canSend: Bool { state != .sending && (crash != nil || !problem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }

    private var form: ReportForm {
        ReportForm(problem: problem.isEmpty ? "–" : problem, contact: contact, details: includesDetails ? details : "–")
    }

    func start() {
        guard UserDefaults.standard.object(forKey: Self.memory) != nil else { return forget() }
        lookForCrash()
        Task { [weak self] in
            try? await Task.sleep(for: Self.delay)
            self?.lookForCrash()
        }
    }

    func open(over level: NSWindow.Level) {
        if state == .sent { clear() }
        if state == .failed { state = .writing }
        if crash != nil { forget() }
        isShown = false
        isOpen = true
        refresh()
        window.show(over: level)
    }

    func refresh() {
        if state == .writing || state == .failed { details = describe() }
    }

    func send() {
        guard canSend else { return }
        state = .sending
        Task {
            do {
                try await form.send()
                forget()
                state = .sent
            } catch {
                Journal.shared.note("report", error)
                state = .failed
            }
        }
    }

    func sendInBrowser() {
        NSWorkspace.shared.open(form.page)
        forget()
        close()
    }

    func close() { window.close() }

    func rest() { isOpen = false }

    func hide() {
        isShown = false
        crash = nil
        forget()
    }

    private func clear() {
        (problem, contact, crash, state) = ("", "", nil, .writing)
    }

    private func forget() {
        UserDefaults.standard.set(Date(), forKey: Self.memory)
    }

    private func lookForCrash() {
        guard crash == nil, let seen = UserDefaults.standard.object(forKey: Self.memory) as? Date, let found = CrashReport.newest(after: seen) else { return }
        crash = found
        isShown = true
    }

    private func describe() -> String {
        let journal = Journal.shared, ending = journal.previous.last?.hasSuffix(Self.farewell)
        var parts = [Self.system, facts(), ["last time: \(ending.map { $0 ? "closed" : "ended suddenly" } ?? "none")", "", "events:"], journal.lines.suffix(Self.lines)]
        if let crash { parts.append(["", "crash:", crash.text]) }
        if ending == false { parts += [["", "events last time:"], journal.previous.suffix(Self.lines)] }
        return clean(parts.joined().joined(separator: "\n"))
    }

    private func clean(_ text: String) -> String {
        let names = secrets() + [Host.current().localizedName, NSFullUserName(), NSUserName()].compactMap { $0 } + NSFullUserName().split(separator: " ").map(String.init)
        return Set(names).filter { $0.count > 2 && $0 != "iPhone" }.sorted { $0.count > $1.count }
            .reduce(text.replacingOccurrences(of: NSHomeDirectory(), with: "~")) {
                $0.replacingOccurrences(of: "(?<![\\p{L}\\p{N}])\(NSRegularExpression.escapedPattern(for: $1))(?![\\p{L}\\p{N}])", with: "…", options: [.regularExpression, .caseInsensitive])
            }
            .replacing(Self.address, with: "…")
    }

    private static var system: [String] {
        let info = Bundle.main.infoDictionary ?? [:], defaults = UserDefaults(suiteName: "com.apple.WindowManager")
        let screens = NSScreen.screens.map { "\(Int($0.frame.width))x\(Int($0.frame.height))@\(Int($0.backingScaleFactor))" }.joined(separator: " ")
        return [
            "iMirror \(info["CFBundleShortVersionString"] ?? "?") (\(info["CFBundleVersion"] ?? "?")), \(AppLanguage.shared.current.rawValue)",
            "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)",
            "Mac: \(value("hw.model")), \(value("machdep.cpu.brand_string"))",
            "screens: \(screens), Stage Manager: \(defaults?.bool(forKey: "GloballyEnabled") ?? false)",
            "allowed: Bluetooth \(CBManager.authorization == .allowedAlways), recording \(CGPreflightScreenCaptureAccess()), camera \(AVCaptureDevice.authorizationStatus(for: .video) == .authorized)"
        ]
    }

    private static func value(_ name: String) -> String {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "?" }
        var bytes = [CChar](repeating: 0, count: size)
        return sysctlbyname(name, &bytes, &size, nil, 0) == 0 ? String(cString: bytes) : "?"
    }
}
