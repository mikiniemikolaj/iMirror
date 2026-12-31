import Foundation

struct GuidePage {
    let symbol: String
    let title: String
    let detail: String
    var steps: [String] = []
    var settings: SystemSettings?
    var settingsTitle = tr("Otwórz ustawienia Maca")
    var next = tr("Dalej")
    var action: String?
    var isOptional = false

    private static let mac = Host.current().localizedName
    private static var macName: String { mac ?? tr("nazwę Maca") }

    init(_ step: PhoneGuide.Step, isChoice: Bool = false, isMacMissing: Bool = false, names: SettingNames = .phone) {
        switch step {
        case .welcome:
            symbol = "iphone.gen3.radiowaves.left.and.right"
            title = tr("iPhone na Macu")
            detail = tr("Połączmy je raz, a potem wystarczy otworzyć iMirror. Na iPhonie niczego nie instalujesz.")
            next = tr("Zaczynamy")
        case .bluetooth:
            symbol = "hand.raised"
            title = tr("Zgoda na Bluetooth")
            detail = tr("iMirror przedstawia się iPhone'owi jako mysz i\u{00A0}klawiatura. Kliknij \(SettingNames.mac.allow), gdy macOS o\u{00A0}to zapyta.")
            settings = .bluetoothAccess
        case .pairing where isChoice:
            symbol = "iphone.gen3"
            title = tr("Wybierz iPhone'a")
            detail = tr("Te iPhone'y są już sparowane z\u{00A0}tym Makiem.")
            action = tr("Sparuj innego iPhone'a")
        case .pairing:
            symbol = "link"
            title = tr("Sparuj iPhone'a")
            detail = tr("Najpierw otwórz na Macu ustawienia Bluetooth i\u{00A0}zostaw je na wierzchu. Potem weź iPhone'a:")
            steps = [tr("Otwórz **\(names.settings)**"), tr("Stuknij **Bluetooth**"), tr("Stuknij **\(Self.macName)**"), tr("Stuknij **\(names.pair)** i\u{00A0}potwierdź na Macu")]
            settings = .bluetooth
        case .pointer:
            symbol = "cursorarrow.rays"
            title = tr("Włącz AssistiveTouch")
            detail = tr("Dzięki temu iPhone zacznie słuchać myszy.")
            steps = [tr("Otwórz **\(names.settings)**"), tr("Stuknij **\(names.accessibility)**"), tr("Stuknij **\(names.touch)**"), tr("Włącz **AssistiveTouch**")]
            next = tr("Zrobione")
        case .recording:
            symbol = "rectangle.dashed.badge.record"
            title = tr("Zgoda na obraz")
            detail = tr("Obraz z\u{00A0}iPhone'a przychodzi przez AirPlay. Włącz iMirror w\u{00A0}ustawieniach nagrywania ekranu. Obraz zostaje na Macu.")
            settings = .recording
        case .mirroring where !AirPlayReceiver.hasWindow:
            symbol = "cable.connector"
            title = tr("Podłącz iPhone'a")
            detail = tr("Na tym Macu ekran iPhone'a widać po kablu. Bez kabla działa to od macOS 27.3.")
            steps = [tr("Podłącz iPhone'a kablem i\u{00A0}odblokuj go"), tr("Stuknij **\(names.trust)** i\u{00A0}wpisz kod"), tr("Gdy Mac zapyta o\u{00A0}aparat, kliknij **\(SettingNames.mac.allow)**")]
        case .mirroring:
            symbol = "rectangle.on.rectangle"
            title = tr("Pokaż ekran")
            detail = isMacMissing
                ? tr("W\u{00A0}ustawieniach Maca włącz „\(SettingNames.mac.receiver)” i\u{00A0}wybierz „\(SettingNames.mac.sameNetwork)”.")
                : tr("Tak włączysz obraz bez kabla. Możesz też po prostu podłączyć iPhone'a kablem.")
            steps = [tr("Otwórz **\(names.controls)**"), tr("Stuknij **\(names.mirroring)**"), tr("Wybierz **\(Self.macName)**"), tr("Jeśli Mac pokaże kod, wpisz go na iPhonie")]
            settings = .airPlay
            settingsTitle = tr("Nie ma Maca na liście?")
        case .starting:
            symbol = "bolt.horizontal.fill"
            title = tr("Samodzielne łączenie")
            detail = tr("iMirror może sam włączać obraz po otwarciu. Musi tylko raz znaleźć przycisk \(names.mirroring) w\u{00A0}\(names.controls). Zgoda na sieć lokalną pozwala mu odróżnić Maca od telewizora.")
            action = tr("Znajdź przycisk")
            next = tr("Pomiń")
            isOptional = true
        case .shortcuts:
            symbol = "square.2.layers.3d"
            title = tr("Dwa skróty na iPhonie")
            detail = tr("Dzięki nim AssistiveTouch włącza się tylko na czas połączenia z\u{00A0}iMirror.")
            steps = [tr("Otwórz **\(names.shortcuts)**, stuknij **+**, a\u{00A0}potem **\(names.edit)**"), tr("Stuknij **\(names.automation)** i\u{00A0}wybierz **Bluetooth**"), tr("Zamiast **\(names.anyDevice)** wybierz **\(Self.macName)**"), tr("Dodaj akcję **\(names.setAssistiveTouch)**"), tr("Drugi skrót zrób tak samo, ale z\u{00A0}**\(names.disconnected)** i\u{00A0}**\(names.off)**")]
        case .ready:
            symbol = "checkmark"
            title = tr("Gotowe")
            detail = tr("Klikaj, przewijaj i\u{00A0}pisz tak, jakby iPhone był częścią Maca.")
            next = tr("Zamknij przewodnik")
        }
    }
}
