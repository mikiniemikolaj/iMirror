import SwiftUI

struct PhoneMessage: View {
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var remote: PhoneRemote
    @ObservedObject var starter: MirrorStarter
    @State private var content = Content(.none)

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
                if let action = content.action {
                    button(action, size: max(12, 15 * scale))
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
        .onReceive(screen.$state.combineLatest(remote.$state, starter.$state, starter.$isLearned)) { picture, control, start, isLearned in
            guard picture != .live else { return }
            let next = Content(picture, start: start, canStart: isLearned && control == .ready)
            if next != content { withAnimation(.easeInOut(duration: 0.3)) { content = next } }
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

    private func button(_ action: Action, size: CGFloat) -> some View {
        Button { action == .start ? starter.start() : action.run() } label: {
            Text(action.title)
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
    enum Action: Hashable {
        case settings(SystemSettings)
        case bringBack
        case start

        var title: String {
            switch self {
            case .settings: "Otwórz ustawienia"
            case .bringBack: "Wróć do iPhone'a"
            case .start: "Połącz"
            }
        }

        func run() {
            switch self {
            case .settings(let page): page.open()
            case .bringBack: MirrorWindow.bringBack()
            case .start: break
            }
        }
    }

    struct Content: Hashable {
        let symbol: String
        let title: String
        let detail: String
        var action: Action?
        var isWaiting = false

        private static let macName = Host.current().localizedName.map { "„\($0)”" } ?? "tego Maca"

        init(_ state: PictureStatus, start: MirrorStarter.State = .idle, canStart: Bool = false) {
            switch state {
            case .none where start == .starting:
                symbol = "iphone.gen3.radiowaves.left.and.right"
                title = "Łączę się z iPhone'em"
                detail = "Włączam Screen Mirroring. Przez kilka sekund nie dotykaj iPhone'a."
                isWaiting = true
            case .none where start == .failed:
                symbol = "iphone.gen3.slash"
                title = "Nie udało się połączyć"
                detail = "Odblokuj iPhone'a i\u{00A0}sprawdź, czy ma włączony AssistiveTouch. Możesz też włączyć Screen Mirroring w\u{00A0}Control Center albo podłączyć kabel."
                action = canStart ? .start : nil
            case .none where canStart:
                symbol = "iphone.gen3"
                title = "iPhone jest w\u{00A0}pobliżu"
                detail = "Odblokuj go i\u{00A0}kliknij Połącz, a\u{00A0}iMirror włączy obraz."
                action = .start
            case .none:
                symbol = "rectangle.on.rectangle"
                title = "Pokaż ekran iPhone'a"
                detail = "Na iPhonie otwórz Control Center, stuknij Screen Mirroring i\u{00A0}wybierz \(Self.macName). Możesz też podłączyć go kablem."
                isWaiting = true
            case .asking(.recording), .blocked(.recording):
                symbol = "rectangle.dashed.badge.record"
                title = "Zgoda na obraz"
                detail = "iMirror bierze obraz z\u{00A0}okna AirPlay. Włącz go w\u{00A0}ustawieniach nagrywania ekranu i\u{00A0}otwórz ponownie."
                action = .settings(.recording)
            case .asking:
                symbol = "camera"
                title = "Zgoda na aparat"
                detail = "Kliknij Pozwól w\u{00A0}okienku o\u{00A0}dostępie do aparatu. macOS traktuje ekran iPhone'a jak aparat."
                isWaiting = true
            case .blocked:
                symbol = "camera"
                title = "Brak zgody na aparat"
                detail = "Włącz iMirror w\u{00A0}ustawieniach prywatności. Bez tego macOS nie pokaże ekranu iPhone'a po kablu."
                action = .settings(.camera)
            case .starting, .live:
                symbol = "iphone"
                title = "Łączę się"
                detail = "Za chwilę pojawi się ekran iPhone'a."
                isWaiting = true
            case .paused:
                symbol = "pause.fill"
                title = "Obraz wstrzymany"
                detail = "Okno AirPlay jest teraz z\u{00A0}boku, więc macOS nie wysyła z\u{00A0}niego obrazu."
                action = .bringBack
            case .failed(let reason):
                symbol = "exclamationmark.triangle"
                title = "Nie widać ekranu"
                detail = reason
            }
        }
    }
}
