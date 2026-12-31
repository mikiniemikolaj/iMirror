import AppKit

@MainActor
enum MainMenu {
    static func make(for stage: PhoneStage) -> NSMenu {
        let bigger = item(tr("Powiększ"), #selector(PhoneStage.makeBigger), "+", for: stage)
        let alsoBigger = item(tr("Powiększ"), #selector(PhoneStage.makeBigger), "=", for: stage)
        alsoBigger.isHidden = true
        alsoBigger.allowsKeyEquivalentWhenHidden = true
        let starting = item(tr("Znajdź przycisk \(SettingNames.phone.mirroring)"), #selector(PhoneStage.findMirroring), for: stage)
        starting.isHidden = !AirPlayReceiver.hasWindow
        let languages = Language.allCases.map { language in
            let item = item(language.name, #selector(PhoneStage.chooseLanguage), for: stage)
            item.representedObject = language
            return item
        }
        let window = submenu(tr("Okno"), [
            item(tr("Minimalizuj"), #selector(NSWindow.performMiniaturize), "m"),
            item(tr("Zamknij"), #selector(NSWindow.performClose), "w")
        ])
        let menu = NSMenu()
        menu.items = [
            submenu("iMirror", [
                item(tr("iMirror…"), #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
                item(tr("Sprawdź aktualizacje…"), #selector(PhoneStage.checkForUpdates), for: stage),
                item(tr("Sprawdzaj aktualizacje automatycznie"), #selector(PhoneStage.toggleUpdates), for: stage),
                .separator(),
                item(tr("Przewodnik"), #selector(PhoneStage.showGuide), for: stage),
                item(tr("Zgłoś problem…"), #selector(PhoneStage.report), for: stage),
                starting,
                submenu(tr("Język"), [item(tr("Automatycznie"), #selector(PhoneStage.chooseLanguage), for: stage), .separator()] + languages),
                .separator(),
                item(tr("Ukryj iMirror"), #selector(NSApplication.hide), "h"),
                item(tr("Ukryj inne"), #selector(NSApplication.hideOtherApplications), "h", [.command, .option]),
                item(tr("Pokaż wszystkie"), #selector(NSApplication.unhideAllApplications)),
                .separator(),
                item(tr("Zakończ iMirror"), #selector(NSApplication.terminate), "q")
            ]),
            submenu("iPhone", [
                item(tr("Twoje iPhone'y"), #selector(PhoneStage.showPhones), "3", for: stage),
                item(tr("Dodaj iPhone'a…"), #selector(PhoneStage.addPhone), for: stage),
                .separator(),
                item(PhoneButton.home.title, #selector(PhoneStage.goHome), PhoneButton.home.key, for: stage),
                item(PhoneButton.apps.title, #selector(PhoneStage.showApps), PhoneButton.apps.key, for: stage),
                item(PhoneButton.lock.title, #selector(PhoneStage.lockPhone), PhoneButton.lock.key, for: stage),
                .separator(),
                item(tr("Zrób zrzut ekranu"), #selector(PhoneStage.takePicture), "s", for: stage),
                item(tr("Nagrywaj ekran"), #selector(PhoneStage.toggleMovie), "r", for: stage),
                .separator(),
                item(tr("Wycisz dźwięk"), #selector(PhoneStage.toggleSound), "m", [.command, .shift], for: stage)
            ]),
            submenu(tr("Widok"), [
                bigger,
                alsoBigger,
                item(tr("Pomniejsz"), #selector(PhoneStage.makeSmaller), "-", for: stage),
                item(tr("Wielkość rzeczywista"), #selector(PhoneStage.showRealSize), "0", for: stage),
                .separator(),
                item(tr("Zawsze na wierzchu"), #selector(PhoneStage.toggleOnTop), "t", [.command, .option], for: stage)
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
