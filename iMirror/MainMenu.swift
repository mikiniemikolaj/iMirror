import AppKit

@MainActor
enum MainMenu {
    static func make(for stage: PhoneStage) -> NSMenu {
        let bigger = item("Powiększ", #selector(PhoneStage.makeBigger), "+", for: stage)
        let alsoBigger = item("Powiększ", #selector(PhoneStage.makeBigger), "=", for: stage)
        alsoBigger.isHidden = true
        alsoBigger.allowsKeyEquivalentWhenHidden = true
        let starting = item("Znajdź przycisk \(SettingNames.phone.mirroring)", #selector(PhoneStage.findMirroring), for: stage)
        starting.isHidden = !AirPlayReceiver.hasWindow
        let window = submenu("Okno", [
            item("Minimalizuj", #selector(NSWindow.performMiniaturize), "m"),
            item("Zamknij", #selector(NSWindow.performClose), "w")
        ])
        let menu = NSMenu()
        menu.items = [
            submenu("iMirror", [
                item("iMirror…", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
                item("Sprawdź aktualizacje…", #selector(PhoneStage.checkForUpdates), for: stage),
                item("Sprawdzaj aktualizacje automatycznie", #selector(PhoneStage.toggleUpdates), for: stage),
                .separator(),
                item("Przewodnik", #selector(PhoneStage.showGuide), for: stage),
                starting,
                .separator(),
                item("Ukryj iMirror", #selector(NSApplication.hide), "h"),
                item("Ukryj inne", #selector(NSApplication.hideOtherApplications), "h", [.command, .option]),
                item("Pokaż wszystkie", #selector(NSApplication.unhideAllApplications)),
                .separator(),
                item("Zakończ iMirror", #selector(NSApplication.terminate), "q")
            ]),
            submenu("iPhone", [
                item("Twoje iPhone'y", #selector(PhoneStage.showPhones), "3", for: stage),
                item("Dodaj iPhone'a…", #selector(PhoneStage.addPhone), for: stage),
                .separator(),
                item(PhoneButton.home.title, #selector(PhoneStage.goHome), PhoneButton.home.key, for: stage),
                item(PhoneButton.apps.title, #selector(PhoneStage.showApps), PhoneButton.apps.key, for: stage),
                item(PhoneButton.lock.title, #selector(PhoneStage.lockPhone), PhoneButton.lock.key, for: stage),
                .separator(),
                item("Zrób zrzut ekranu", #selector(PhoneStage.takePicture), "s", for: stage),
                item("Nagrywaj ekran", #selector(PhoneStage.toggleMovie), "r", for: stage),
                .separator(),
                item("Wycisz dźwięk", #selector(PhoneStage.toggleSound), "m", [.command, .shift], for: stage)
            ]),
            submenu("Widok", [
                bigger,
                alsoBigger,
                item("Pomniejsz", #selector(PhoneStage.makeSmaller), "-", for: stage),
                item("Wielkość rzeczywista", #selector(PhoneStage.showRealSize), "0", for: stage)
            ]),
            window
        ]
        NSApp.windowsMenu = window.submenu
        return menu
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let menu = NSMenu(title: title)
        menu.items = items
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    private static func item(
        _ title: String, _ action: Selector, _ key: String = "",
        _ modifiers: NSEvent.ModifierFlags = .command, for target: AnyObject? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = target
        return item
    }
}
