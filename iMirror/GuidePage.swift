import Foundation

struct GuidePage {
    let symbol: String
    let title: String
    let detail: String
    var steps: [String] = []
    var settings: SystemSettings?
    var next = "Dalej"
    var action: String?

    private static let macName = Host.current().localizedName ?? "nazwę Maca"

    var isOptional: Bool { next == "Pomiń" }

    init(_ step: PhoneGuide.Step, isChoice: Bool = false) {
        switch step {
        case .welcome:
            symbol = "iphone.gen3.radiowaves.left.and.right"
            title = "iPhone na Macu"
            detail = "Połączmy je raz, a potem wystarczy otworzyć iMirror. Na iPhonie niczego nie instalujesz."
            next = "Zaczynamy"
        case .bluetooth:
            symbol = "hand.raised"
            title = "Zgoda na Bluetooth"
            detail = "iMirror przedstawia się iPhone'owi jako mysz i\u{00A0}klawiatura. Kliknij Pozwól, gdy macOS o\u{00A0}to zapyta."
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
            steps = ["Otwórz **Settings**", "Stuknij **Bluetooth**", "Stuknij **\(Self.macName)**", "Potwierdź **Pair** na iPhonie i\u{00A0}na Macu"]
            settings = .bluetooth
        case .pointer:
            symbol = "cursorarrow.rays"
            title = "Włącz AssistiveTouch"
            detail = "Dzięki temu iPhone zacznie słuchać myszy."
            steps = ["Otwórz **Settings**", "Stuknij **Accessibility**", "Stuknij **Touch**", "Włącz **AssistiveTouch**"]
            next = "Zrobione"
        case .recording:
            symbol = "rectangle.dashed.badge.record"
            title = "Zgoda na obraz"
            detail = "Obraz z\u{00A0}iPhone'a przychodzi przez AirPlay. Włącz iMirror w\u{00A0}ustawieniach nagrywania ekranu. Obraz zostaje na Macu."
            settings = .recording
        case .mirroring:
            symbol = "rectangle.on.rectangle"
            title = "Pokaż ekran"
            detail = "To robisz za każdym razem, gdy chcesz zobaczyć iPhone'a. Możesz też podłączyć go kablem."
            steps = ["Otwórz **Control Center**", "Stuknij **Screen Mirroring**", "Wybierz **\(Self.macName)**"]
        case .starting:
            symbol = "bolt.horizontal.fill"
            title = "Samodzielne łączenie"
            detail = "iMirror może sam włączać obraz po otwarciu. Musi tylko raz znaleźć przycisk Screen Mirroring w\u{00A0}Control Center. Zgoda na sieć lokalną pozwala mu odróżnić Maca od telewizora."
            action = "Znajdź przycisk"
            next = "Pomiń"
        case .shortcuts:
            symbol = "square.2.layers.3d"
            title = "Dwa skróty na iPhonie"
            detail = "Dzięki nim AssistiveTouch włącza się tylko na czas połączenia z\u{00A0}iMirror."
            steps = ["Otwórz **Shortcuts**, stuknij **+**, a\u{00A0}potem **Edit**", "Stuknij **Automation** i\u{00A0}wybierz **Bluetooth**", "Zamiast **Any Device** wybierz **\(Self.macName)**", "Dodaj akcję **Set AssistiveTouch**", "Drugi skrót zrób tak samo, ale z\u{00A0}**Disconnected** i\u{00A0}**Off**"]
        case .ready:
            symbol = "checkmark"
            title = "Gotowe"
            detail = "Klikaj, przewijaj i\u{00A0}pisz tak, jakby iPhone był częścią Maca."
            next = "Zamknij przewodnik"
        }
    }
}
