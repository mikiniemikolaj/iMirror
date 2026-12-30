import AppKit
import Combine

@main
@MainActor
final class iMirrorApp: NSObject, NSApplicationDelegate {
    private let screen = PhoneScreen()
    private let remote = PhoneRemote()
    private let sound = PhoneSound()
    private lazy var shots = PhoneShots(screen: screen)
    private lazy var stage = PhoneStage(screen: screen, remote: remote, sound: sound, shots: shots)
    private var links: Set<AnyCancellable> = []

    static func main() {
        let app = NSApplication.shared
        let delegate = iMirrorApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(for: stage)
        stage.open()
        screen.$state.sink { [sound, shots] state in
            sound.look()
            if state != .live { shots.endMovie() }
        }.store(in: &links)
        screen.start()
        remote.start()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        remote.connect()
        screen.wake()
    }

    func applicationWillTerminate(_ notification: Notification) {
        remote.stop()
        sound.play()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        stage.reveal()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
