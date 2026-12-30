import Foundation

struct GuidePage {
    let symbol: String
    let title: String
    let detail: String
    var steps: [String] = []
    var settings: SystemSettings?
    var settingsTitle = "Otwórz ustawienia Maca"
    var next = "Dalej"
    var action: String?

    private static let macName = Host.current().localizedName ?? "nazwę Maca"

    var isOptional: Bool { next == "Pomiń" }

    init(_ step: PhoneGuide.Step, isChoice: Bool = false, isMacMissing: Bool = false, names: SettingNames = .phone) {
        switch step {
        case .welcome:
            symbol = "iphone.gen3.radiowaves.left.and.right"
            title = "iPhone na Macu"
            detail = "Połączmy je raz, a potem wystarczy otworzyć iMirror. Na iPhonie niczego nie instalujesz."
            next = "Zaczynamy"
        case .bluetooth:
            symbol = "hand.raised"
            title = "Zgoda na Bluetooth"
            detail = "iMirror przedstawia się iPhone'owi jako mysz i\u{00A0}klawiatura. Kliknij \(SettingNames.mac.allow), gdy macOS o\u{00A0}to zapyta."
            settings = .bluetoothAccess
        case .pairing where isChoice:
            symbol = "iphone.gen3"
            title = "Wybierz iPhone'a"
            detail = "Te iPhone'y są już sparowane z\u{00A0}tym Makiem."
            action = "Sparuj innego iPhone'a"
        case .pairing:
            symbol = "link"
            title = "Sparuj iPhone'a"
            detail = "Najpierw otwórz na Macu ustawienia Bluetooth i\u{00A0}zostaw je na wierzchu. Potem weź iPhone'a:"
            steps = ["Otwórz **\(names.settings)**", "Stuknij **Bluetooth**", "Stuknij **\(Self.macName)**", "Stuknij **\(names.pair)** i\u{00A0}potwierdź na Macu"]
            settings = .bluetooth
        case .pointer:
            symbol = "cursorarrow.rays"
            title = "Włącz AssistiveTouch"
            detail = "Dzięki temu iPhone zacznie słuchać myszy."
            steps = ["Otwórz **\(names.settings)**", "Stuknij **\(names.accessibility)**", "Stuknij **\(names.touch)**", "Włącz **AssistiveTouch**"]
            next = "Zrobione"
        case .recording:
            symbol = "rectangle.dashed.badge.record"
            title = "Zgoda na obraz"
            detail = "Obraz z\u{00A0}iPhone'a przychodzi przez AirPlay. Włącz iMirror w\u{00A0}ustawieniach nagrywania ekranu. Obraz zostaje na Macu."
            settings = .recording
        case .mirroring where !AirPlayReceiver.hasWindow:
            symbol = "cable.connector"
            title = "Podłącz iPhone'a"
            detail = "Na tym Macu ekran iPhone'a widać po kablu. Bez kabla działa to od macOS 27.3."
            steps = ["Podłącz iPhone'a kablem i\u{00A0}odblokuj go", "Stuknij **\(names.trust)** i\u{00A0}wpisz kod", "Gdy Mac zapyta o\u{00A0}aparat, kliknij **\(SettingNames.mac.allow)**"]
        case .mirroring:
            symbol = "rectangle.on.rectangle"
            title = "Pokaż ekran"
            detail = isMacMissing
                ? "W\u{00A0}ustawieniach Maca włącz „\(SettingNames.mac.receiver)” i\u{00A0}wybierz „\(SettingNames.mac.sameNetwork)”."
                : "Tak włączysz obraz bez kabla. Możesz też po prostu podłączyć iPhone'a kablem."
            steps = ["Otwórz **\(names.controls)**", "Stuknij **\(names.mirroring)**", "Wybierz **\(Self.macName)**", "Jeśli Mac pokaże kod, wpisz go na iPhonie"]
            settings = .airPlay
            settingsTitle = "Nie ma Maca na liście?"
        case .starting:
            symbol = "bolt.horizontal.fill"
            title = "Samodzielne łączenie"
            detail = "iMirror może sam włączać obraz po otwarciu. Musi tylko raz znaleźć przycisk \(names.mirroring) w\u{00A0}\(names.controls). Zgoda na sieć lokalną pozwala mu odróżnić Maca od telewizora."
            action = "Znajdź przycisk"
            next = "Pomiń"
        case .shortcuts:
            symbol = "square.2.layers.3d"
            title = "Dwa skróty na iPhonie"
            detail = "Dzięki nim AssistiveTouch włącza się tylko na czas połączenia z\u{00A0}iMirror."
            steps = ["Otwórz **\(names.shortcuts)**, stuknij **+**, a\u{00A0}potem **\(names.edit)**", "Stuknij **\(names.automation)** i\u{00A0}wybierz **Bluetooth**", "Zamiast **\(names.anyDevice)** wybierz **\(Self.macName)**", "Dodaj akcję **\(names.setAssistiveTouch)**", "Drugi skrót zrób tak samo, ale z\u{00A0}**\(names.disconnected)** i\u{00A0}**\(names.off)**"]
        case .ready:
            symbol = "checkmark"
            title = "Gotowe"
            detail = "Klikaj, przewijaj i\u{00A0}pisz tak, jakby iPhone był częścią Maca."
            next = "Zamknij przewodnik"
        }
    }
}
