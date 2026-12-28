import SwiftUI

@main
struct iMirrorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Window("iMirror", id: "main") {
            MainView(screen: delegate.screen, remote: delegate.remote)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let screen = PhoneScreen()
    let remote = PhoneRemote()

    func applicationDidFinishLaunching(_ notification: Notification) {
        screen.start()
        remote.start()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        remote.connect()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
