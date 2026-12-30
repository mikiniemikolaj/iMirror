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
        case .live: Part(text: "Na żywo", color: .green)
        case .starting: Part(text: "Łączę się…", color: .orange)
        case .paused: Part(text: "Wstrzymany", color: .orange)
        case .asking, .blocked: Part(text: "Brak zgody", color: .red)
        case .failed: Part(text: "Błąd", color: .red)
        case .none: Part(text: "Wyłączony", color: .secondary)
        }
        isOff = control == .off
        self.isIgnored = isIgnored && control == .ready
        self.control = switch control {
        case .ready: isIgnored ? Part(text: "Bez odpowiedzi", color: .orange) : Part(text: "Gotowe", color: .green)
        case .connecting: Part(text: "Łączę się…", color: .orange)
        case .askingForBluetooth, .bluetoothDenied: Part(text: "Brak zgody", color: .red)
        case .bluetoothOff: Part(text: "Bluetooth wyłączony", color: .red)
        case .notPaired: Part(text: "Nie sparowano", color: .red)
        case .off: Part(text: "Wyłączone", color: .secondary)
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
        case (true, true): "iPhone połączony"
        case (true, false): "Widać ekran iPhone'a"
        case (false, true): "Czekam na obraz"
        case (false, false): "iPhone niepołączony"
        }
    }

    var detail: String {
        switch (isPictureOn, isControlOn) {
        case (true, true): "Obraz i sterowanie działają"
        case (true, false): isIgnored ? "Włącz AssistiveTouch na iPhonie" : "Sterowanie jeszcze się łączy"
        case (false, true): AirPlayReceiver.hasWindow ? "Włącz \(SettingNames.phone.mirroring) na iPhonie" : "Podłącz iPhone'a kablem"
        case (false, false): isOff ? "Otwórz iMirror, żeby się połączyć" : AirPlayReceiver.hasWindow ? "Odblokuj iPhone'a i włącz \(SettingNames.phone.mirroring)" : "Podłącz iPhone'a kablem i odblokuj go"
        }
    }
}
