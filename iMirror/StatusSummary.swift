import SwiftUI

struct StatusSummary: Equatable {
    struct Part: Equatable {
        let text: String
        let color: Color
    }

    let picture: Part
    let control: Part
    let isOff: Bool
    let isIgnored: Bool

    init(picture: PictureStatus, control: PhoneRemote.State, isIgnored: Bool) {
        self.picture = switch picture {
        case .live: Part(text: tr("Na żywo"), color: .green)
        case .starting: Part(text: tr("Łączę się…"), color: .orange)
        case .paused: Part(text: tr("Wstrzymany"), color: .orange)
        case .asking, .blocked: Part(text: tr("Brak zgody"), color: .red)
        case .failed: Part(text: tr("Błąd"), color: .red)
        case .none: Part(text: tr("Wyłączony"), color: .secondary)
        }
        isOff = control == .off
        self.isIgnored = isIgnored && control == .ready
        self.control = switch control {
        case .ready: isIgnored ? Part(text: tr("Bez odpowiedzi"), color: .orange) : Part(text: tr("Gotowe"), color: .green)
        case .connecting: Part(text: tr("Łączę się…"), color: .orange)
        case .askingForBluetooth, .bluetoothDenied: Part(text: tr("Brak zgody"), color: .red)
        case .bluetoothOff: Part(text: tr("Bluetooth wyłączony"), color: .red)
        case .notPaired: Part(text: tr("Nie sparowano"), color: .red)
        case .off: Part(text: tr("Wyłączone"), color: .secondary)
        }
    }

    private var isPictureOn: Bool { picture.color == .green }
    private var isControlOn: Bool { control.color == .green }

    var symbol: String {
        if isPictureOn, isControlOn { return "iphone.gen3.radiowaves.left.and.right" }
        return isPictureOn || isControlOn ? "iphone.gen3" : "iphone.gen3.slash"
    }

    var title: String {
        switch (isPictureOn, isControlOn) {
        case (true, true): tr("iPhone połączony")
        case (true, false): tr("Widać ekran iPhone'a")
        case (false, true): tr("Czekam na obraz")
        case (false, false): tr("iPhone niepołączony")
        }
    }

    var detail: String {
        switch (isPictureOn, isControlOn) {
        case (true, true): tr("Obraz i sterowanie działają")
        case (true, false): isIgnored ? tr("Włącz AssistiveTouch na iPhonie") : tr("Sterowanie jeszcze się łączy")
        case (false, true): AirPlayReceiver.hasWindow ? tr("Włącz \(SettingNames.phone.mirroring) na iPhonie") : tr("Podłącz iPhone'a kablem")
        case (false, false): isOff ? tr("Otwórz iMirror, żeby się połączyć") : AirPlayReceiver.hasWindow ? tr("Odblokuj iPhone'a i włącz \(SettingNames.phone.mirroring)") : tr("Podłącz iPhone'a kablem i odblokuj go")
        }
    }
}
