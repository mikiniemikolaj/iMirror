import AppKit

@main
@MainActor
final class iMirrorApp: NSObject, NSApplicationDelegate {
    private let screen = PhoneScreen()
    private let remote = PhoneRemote()
    private lazy var stage = PhoneStage(screen: screen, remote: remote)

    static func main() {
        let app = NSApplication.shared
        let delegate = iMirrorApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(for: stage)
        stage.open()
        screen.start()
        remote.start()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        remote.connect()
        screen.wake()
    }

    func applicationWillTerminate(_ notification: Notification) {
        remote.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        stage.reveal()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
