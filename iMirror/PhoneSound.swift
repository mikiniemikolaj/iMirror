import AppKit
import CoreAudio

final class PhoneSound: ObservableObject {
    @Published private(set) var isMuted = UserDefaults.standard.bool(forKey: PhoneSound.memory)
    @Published private(set) var isDenied = false
    var isWired = false { didSet { if isWired != oldValue { look() } } }

    private static let memory = "isMuted"
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    private static let rest = 8.0

    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var silenced: AudioObjectID?

    init() {
        var list = Self.question(kAudioHardwarePropertyProcessObjectList)
        AudioObjectAddPropertyListenerBlock(Self.system, &list, .main) { [weak self] _, _ in self?.look() }
    }

    func toggle() {
        guard !isMuted, !isWired else { return mute(!isMuted) }
        SoundAccess.ask { [weak self] isAllowed in
            isAllowed ? self?.mute(true) : self?.refuse()
        }
    }

    func look() {
        if isMuted, !isWired, !SoundAccess.isAllowed { isMuted = false }
        let process = isMuted && !isWired ? Self.player() : nil
        guard process != silenced else { return }
        play()
        guard let process else { return }
        let silence = CATapDescription(stereoMixdownOfProcesses: [process])
        silence.isPrivate = true
        silence.muteBehavior = .muted
        guard AudioHardwareCreateProcessTap(silence, &tap) == noErr else { return }
        silenced = process
    }

    func play() {
        guard silenced != nil else { return }
        AudioHardwareDestroyProcessTap(tap)
        silenced = nil
    }

    private func mute(_ isMuted: Bool) {
        self.isMuted = isMuted
        isDenied = false
        UserDefaults.standard.set(isMuted, forKey: Self.memory)
        look()
    }

    private func refuse() {
        isDenied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.rest) { [weak self] in self?.isDenied = false }
    }

    private static func player() -> AudioObjectID? {
        let receiver = NSRunningApplication.runningApplications(withBundleIdentifier: MirrorWindow.receiver).first
        guard var pid = receiver?.processIdentifier else { return nil }
        var question = question(kAudioHardwarePropertyTranslatePIDToProcessObject)
        var process = AudioObjectID(kAudioObjectUnknown), size = UInt32(MemoryLayout<AudioObjectID>.size)
        let result = AudioObjectGetPropertyData(system, &question, UInt32(MemoryLayout<pid_t>.size), &pid, &size, &process)
        return result == noErr && process != kAudioObjectUnknown ? process : nil
    }

    private static func question(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
}
