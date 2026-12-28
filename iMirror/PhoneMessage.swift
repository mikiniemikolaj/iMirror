import SwiftUI

struct PhoneMessage: View {
    @ObservedObject var screen: PhoneScreen
    @State private var content = Content(.askingForCamera)

    var body: some View {
        GeometryReader { place in
            let scale = place.size.width / PhoneShape.screen.width
            VStack(spacing: 0) {
                symbol(size: max(56, 78 * scale))
                Text(content.title)
                    .font(.system(size: max(15, 23 * scale), weight: .semibold, design: .rounded))
                    .padding(.top, 22 * scale)
                Text(content.detail)
                    .font(.system(size: max(12, 15.5 * scale)))
                    .foregroundStyle(.white.opacity(0.65))
                    .lineSpacing(2)
                    .padding(.top, 8 * scale)
                if let settings = content.settings {
                    settingsButton(size: max(12, 15 * scale), action: settings.open)
                        .padding(.top, max(14, 22 * scale))
                }
            }
            .id(content)
            .transition(.opacity)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 30 * scale)
            .frame(width: place.size.width, height: place.size.height)
        }
        .environment(\.colorScheme, .dark)
        .onReceive(screen.$state) { state in
            guard state != .live else { return }
            withAnimation(.easeInOut(duration: 0.3)) { content = Content(state) }
        }
    }

    private func symbol(size: CGFloat) -> some View {
        Image(systemName: content.symbol)
            .font(.system(size: size * 0.42, weight: .medium))
            .symbolEffect(.pulse, options: .repeat(5), isActive: content.isWaiting)
            .frame(width: size, height: size)
            .background(.white.opacity(0.1), in: .circle)
            .overlay(Circle().strokeBorder(.white.opacity(0.16)))
            .accessibilityHidden(true)
    }

    private func settingsButton(size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("Otwórz ustawienia")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, size * 1.3)
                .padding(.vertical, size * 0.6)
                .background(.white, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.press)
    }
}

private extension PhoneMessage {
    struct Content: Hashable {
        let symbol: String
        let title: String
        let detail: String
        var settings: SystemSettings?
        var isWaiting = false

        init(_ state: PhoneScreen.State) {
            switch state {
            case .askingForCamera:
                symbol = "camera"
                title = "Zgoda na aparat"
                detail = "Kliknij Pozwól w\u{00A0}okienku o\u{00A0}dostępie do aparatu. macOS traktuje ekran iPhone'a jak aparat."
                isWaiting = true
            case .cameraDenied:
                symbol = "camera"
                title = "Brak zgody na aparat"
                detail = "Włącz iMirror w\u{00A0}ustawieniach prywatności. Bez tego macOS nie pokaże ekranu iPhone'a."
                settings = .camera
            case .waitingForPhone:
                symbol = "cable.connector"
                title = "Podłącz iPhone'a"
                detail = "Podłącz go kablem, odblokuj i\u{00A0}stuknij Zaufaj. Jeśli obraz się nie pojawi, odłącz kabel i\u{00A0}podłącz go jeszcze raz."
                isWaiting = true
            case .starting, .live:
                symbol = "iphone"
                title = "Łączę się"
                detail = "Za chwilę pojawi się ekran iPhone'a."
                isWaiting = true
            case .failed(let reason):
                symbol = "exclamationmark.triangle"
                title = "Nie widać ekranu"
                detail = reason
            }
        }
    }
}
