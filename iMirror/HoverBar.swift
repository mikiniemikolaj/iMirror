import SwiftUI

struct HoverBar: View {
    @ObservedObject var stage: PhoneStage
    @ObservedObject var sound: PhoneSound
    @ObservedObject var shots: PhoneShots
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 6) {
            WindowButton(symbol: "xmark", label: tr("Zamknij"), color: Color(red: 1, green: 0.37, blue: 0.34), action: stage.close)
            WindowButton(symbol: "minus", label: tr("Minimalizuj"), color: Color(red: 1, green: 0.74, blue: 0.18), action: stage.minimize)
            line
            IconButton(symbol: "iphone.gen3", label: tr("Twoje iPhone'y")) { stage.isListShown ? stage.hidePhones() : stage.showPhones() }
            IconButton(
                symbol: stage.staysOnTop ? "pin.fill" : "pin",
                label: stage.staysOnTop ? tr("Nie trzymaj na wierzchu") : tr("Trzymaj na wierzchu"),
                color: stage.staysOnTop ? .blue : .primary,
                action: stage.toggleOnTop
            )
            line
            ForEach(PhoneButton.allCases, id: \.self) { button in
                IconButton(symbol: button.symbol, label: button.title) { stage.push(button) }
            }
            IconButton(
                symbol: sound.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                label: sound.isMuted ? tr("Włącz dźwięk") : tr("Wycisz dźwięk"),
                action: sound.toggle
            )
            line
            IconButton(symbol: "camera.fill", label: tr("Zrób zrzut ekranu"), action: shots.takePicture)
            IconButton(
                symbol: shots.started == nil ? "record.circle" : "stop.circle.fill",
                label: shots.started == nil ? tr("Nagrywaj ekran") : tr("Zakończ nagrywanie"),
                color: shots.started == nil ? .primary : .red,
                action: shots.toggleMovie
            )
            if shots.started != nil {
                MovieTime(started: shots.started)
                    .foregroundStyle(.red)
                    .transition(.opacity)
            }
        }
        .animation(.spring(duration: 0.3), value: shots.started)
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(BarBackground())
        .clipShape(.capsule)
        .overlay(Capsule().strokeBorder(.primary.opacity(0.14)))
        .shadow(color: .black.opacity(0.22), radius: 8, y: 3)
        .scaleEffect(stage.isBarShown || reduceMotion ? 1 : 0.9, anchor: .bottom)
        .offset(y: stage.isBarShown || reduceMotion ? 0 : 10)
        .opacity(stage.isBarShown ? 1 : 0)
        .allowsHitTesting(stage.isBarShown)
        .animation(stage.isBarShown ? .spring(duration: 0.35, bounce: 0.25) : .easeIn(duration: 0.18), value: stage.isBarShown)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var line: some View {
        Capsule()
            .fill(.primary.opacity(0.15))
            .frame(width: 1, height: 18)
            .padding(.horizontal, 4)
    }
}

private struct WindowButton: View {
    let symbol: String
    let label: String
    let color: Color
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 8, weight: .heavy))
                .foregroundStyle(.black.opacity(isHovered ? 0.6 : 0))
                .frame(width: 15, height: 15)
                .background(color, in: .circle)
                .padding(5)
                .contentShape(.circle)
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}

struct BarBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
