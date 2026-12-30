import Foundation

enum AirPlayReceiver {
    static let hasWindow = ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0))

    private static let settings = "com.apple.airplay" as CFString
    private static let choice = "AirPlayReceiverPreferredDisplayUUID" as CFString
    private static let fullScreen = "AirPlayReceiverTakeoverModeEnabled" as CFString
    private static let memory = "formerFullScreen"

    static var screen: String? {
        get { read(choice) as? String }
        set { write(newValue as CFString?, for: choice) }
    }

    static var isBorrowed: Bool { UserDefaults.standard.object(forKey: memory) != nil }
    static var isFullScreen: Bool { read(fullScreen) as? Bool ?? true }

    static func leaveFullScreen() {
        guard hasWindow, isFullScreen else { return }
        UserDefaults.standard.set(read(fullScreen) != nil, forKey: memory)
        write(kCFBooleanFalse, for: fullScreen)
    }

    static func restoreFullScreen() {
        guard let wasChosen = UserDefaults.standard.object(forKey: memory) as? Bool, MirrorWindow.current() == nil else { return }
        UserDefaults.standard.removeObject(forKey: memory)
        if !isFullScreen { write(wasChosen ? kCFBooleanTrue : nil, for: fullScreen) }
    }

    private static func read(_ key: CFString) -> CFPropertyList? { CFPreferencesCopyAppValue(key, settings) }

    private static func write(_ value: CFPropertyList?, for key: CFString) {
        CFPreferencesSetAppValue(key, value, settings)
        CFPreferencesAppSynchronize(settings)
    }
}
