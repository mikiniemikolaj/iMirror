import SwiftUI

struct RemoteNotice: View {
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var remote: PhoneRemote
    @ObservedObject var sound: PhoneSound
    @ObservedObject var shots: PhoneShots
    let guide: PhoneGuide
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var last = Content(.connecting)

    var body: some View {
        let problem = Content(sound, shots), now = problem ?? Content(remote.state, isIgnored: remote.isIgnored)
        let isShown = screen.state == .live && (remote.state != .ready || remote.isIgnored || problem != nil)
        let content = isShown ? now : last
        Button { content.opensGuide ? guide.begin(at: .pointer) : content.settings?.open() } label: {
            HStack(spacing: 7) {
                Image(systemName: content.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(content.isActive ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                    .symbolEffect(.pulse, options: .repeat(5), isActive: isShown && !content.isActive)
                Text(content.text)
                    .font(.system(size: 12, weight: .medium))
                if content.isActive {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .padding(.horizontal, 13)
            .frame(height: 30)
            .background(BarBackground())
            .clipShape(.capsule)
            .overlay(Capsule().strokeBorder(.primary.opacity(0.14)))
            .shadow(color: .black.opacity(0.22), radius: 7, y: 2)
            .contentShape(.capsule)
        }
        .buttonStyle(.press)
        .disabled(!content.isActive)
        .scaleEffect(isShown || reduceMotion ? 1 : 0.9)
        .opacity(isShown ? 1 : 0)
        .allowsHitTesting(isShown)
        .animation(.spring(duration: 0.35, bounce: 0.2), value: isShown)
        .animation(.easeInOut(duration: 0.2), value: content)
        .onChange(of: now, initial: true) { if isShown { last = now } }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private extension RemoteNotice {
    struct Content: Equatable {
        let symbol: String
        let text: String
        var settings: SystemSettings?
        var opensGuide = false

        var isActive: Bool { settings != nil || opensGuide }

        init?(_ sound: PhoneSound, _ shots: PhoneShots) {
            guard let text = sound.isDenied ? tr("Zezwól na nagrywanie dźwięku") : shots.problem else { return nil }
            self.text = text
            settings = sound.isDenied ? .recording : nil
            symbol = "exclamationmark.triangle.fill"
        }

        init(_ state: PhoneRemote.State, isIgnored: Bool = false) {
            switch state {
            case .ready where isIgnored:
                symbol = "cursorarrow.slash"
                text = tr("Włącz AssistiveTouch na iPhonie")
                opensGuide = true
            case .askingForBluetooth:
                symbol = "hand.raised"
                text = tr("Kliknij \(SettingNames.mac.allow) w okienku o Bluetooth")
            case .bluetoothDenied:
                symbol = "exclamationmark.triangle.fill"
                text = tr("Brak zgody na Bluetooth")
                settings = .bluetoothAccess
            case .bluetoothOff:
                symbol = "exclamationmark.triangle.fill"
                text = tr("Włącz Bluetooth na Macu")
                settings = .bluetooth
            case .notPaired:
                symbol = "exclamationmark.triangle.fill"
                text = tr("Sparuj iPhone'a z tym Makiem")
                settings = .bluetooth
            case .off, .connecting, .ready:
                symbol = "cursorarrow.rays"
                text = tr("Łączę sterowanie…")
            }
        }
    }
}
