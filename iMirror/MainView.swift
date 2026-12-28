import SwiftUI

struct MainView: View {
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var remote: PhoneRemote
    @State private var touch: Touch?

    private struct Touch: Equatable {
        let id = UUID()
        let point: CGPoint
    }

    private let height: CGFloat = 720

    var body: some View {
        HStack(alignment: .center, spacing: 32) {
            phone
            VStack(alignment: .leading, spacing: 14) {
                Text("iMirror")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("Ekran iPhone'a na Macu")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
                StepCard(symbol: "iphone", title: "Obraz", detail: screenDetail, status: screenStatus)
                StepCard(symbol: "cursorarrow.rays", title: "Sterowanie", detail: remoteDetail, status: remoteStatus)
            }
            .frame(width: 290)
        }
        .padding(36)
        .background(LinearGradient(colors: [Color(white: 0.13), Color(white: 0.07)], startPoint: .top, endPoint: .bottom))
        .preferredColorScheme(.dark)
    }

    private var phone: some View {
        let width = height * screen.size.width / max(screen.size.height, 1)
        let radius = min(width, height) * 0.14
        return ZStack {
            Color.black
            ScreenView(feed: screen.feed) { point in
                remote.tap(at: point)
                withAnimation(.easeOut(duration: 0.45)) { touch = Touch(point: point) }
            }
            .opacity(screen.state == .live ? 1 : 0)
            if screen.state != .live {
                Image(systemName: "cable.connector")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(.secondary)
            }
            if let touch {
                TouchMark()
                    .id(touch.id)
                    .position(x: touch.point.x * width, y: touch.point.y * height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: radius, style: .continuous))
        .padding(7)
        .background(.black, in: .rect(cornerRadius: radius + 7, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: radius + 7, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.12)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
        }
        .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: screen.size)
    }

    private var screenDetail: String {
        switch screen.state {
        case .askingForCamera: "Kliknij Pozwól w okienku o dostępie do aparatu. macOS traktuje ekran iPhone'a jak aparat."
        case .cameraDenied: "Brak zgody. Włącz iMirror w Ustawieniach systemowych: Prywatność i ochrona, Aparat."
        case .waitingForPhone: "Podłącz iPhone'a kablem, odblokuj go i stuknij Zaufaj. Jeśli po chwili nadal nie widać obrazu, otwórz iMirror ponownie."
        case .starting: "Łączę się z ekranem iPhone'a…"
        case .live: "\(Int(screen.size.width)) × \(Int(screen.size.height)), teraz \(screen.framesPerSecond) kl./s"
        case .failed(let reason): reason
        }
    }

    private var screenStatus: StepCard.Status {
        switch screen.state {
        case .live: .done
        case .cameraDenied, .failed: .problem
        default: .waiting
        }
    }

    private var remoteDetail: String {
        switch remote.state {
        case .askingForBluetooth: "Kliknij Pozwól w okienku o używaniu Bluetooth."
        case .bluetoothDenied: "Brak zgody. Włącz iMirror w Ustawieniach systemowych: Prywatność i ochrona, Bluetooth."
        case .bluetoothOff: "Włącz Bluetooth na Macu."
        case .notPaired: "Sparuj iPhone'a z tym Makiem w Ustawieniach systemowych: Bluetooth."
        case .connecting: "Łączę się z iPhone'em przez Bluetooth…"
        case .ready: "Kliknij w ekran po lewej, a iPhone zareaguje w tym samym miejscu. Na telefonie musi być włączone AssistiveTouch."
        }
    }

    private var remoteStatus: StepCard.Status {
        switch remote.state {
        case .ready: .done
        case .bluetoothDenied, .bluetoothOff, .notPaired: .problem
        default: .waiting
        }
    }
}

struct StepCard: View {
    enum Status {
        case waiting
        case done
        case problem
    }

    let symbol: String
    let title: String
    let detail: String
    let status: Status

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.16), in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(.white.opacity(0.06), in: .rect(cornerRadius: 16))
        .animation(.easeInOut(duration: 0.25), value: detail)
    }

    private var tint: Color {
        switch status {
        case .waiting: .orange
        case .done: .green
        case .problem: .red
        }
    }
}

struct TouchMark: View {
    @State private var isShown = false

    var body: some View {
        Circle()
            .strokeBorder(.white, lineWidth: 2)
            .frame(width: 34, height: 34)
            .scaleEffect(isShown ? 1.5 : 0.4)
            .opacity(isShown ? 0 : 0.9)
            .onAppear { withAnimation(.easeOut(duration: 0.45)) { isShown = true } }
    }
}
