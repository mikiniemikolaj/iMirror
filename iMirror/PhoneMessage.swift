import SwiftUI

struct PhoneMessage: View {
    let stage: PhoneStage
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var remote: PhoneRemote
    @ObservedObject var starter: MirrorStarter
    @ObservedObject var book: PhoneBook
    @ObservedObject var update: AppUpdate
    @ObservedObject var reporter: Reporter
    @State private var content = Content(.none)

    static let top: CGFloat = 72

    var body: some View {
        GeometryReader { place in
            let scale = min(place.size.width / PhoneShape.page.width, place.size.height / PhoneShape.page.height)
            let size = max(12, 14.5 * scale), hasNotice = update.isShown || reporter.isShown
            let top = Self.top * scale + (hasNotice ? NoticeCard.size.height : 0)
            VStack(spacing: 0) {
                Spacer(minLength: book.phone == nil ? 0 : top + size * 3)
                ViewThatFits(in: .vertical) {
                    message(scale: scale, hasSymbol: true)
                    message(scale: scale, hasSymbol: false)
                }
                .layoutPriority(1)
                Spacer(minLength: 0)
            }
            .id(content)
            .transition(.opacity)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 30 * scale)
            .frame(maxWidth: PhoneShape.page.width * max(scale, 0.6))
            .frame(width: place.size.width, height: place.size.height)
            .overlay(alignment: .top) {
                if let phone = book.phone {
                    name(of: phone, size: size)
                        .padding(.top, top)
                        .animation(.spring(duration: 0.45, bounce: 0.25), value: hasNotice)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: book.phone?.label)
        }
        .environment(\.colorScheme, .dark)
        .onReceive(screen.$state.combineLatest(remote.$state, starter.$state, starter.$isLearned)) { picture, control, start, isLearned in
            show(Content(picture, start: start, control: control, isLearned: isLearned, choice: choice), instead: picture)
        }
        .onChange(of: choice) { _, choice in
            show(Content(screen.state, start: starter.state, control: remote.state, isLearned: starter.isLearned, choice: choice), instead: screen.state)
        }
    }

    private var choice: Choice {
        if book.phone != nil { return .made }
        return book.phones.isEmpty && book.others.isEmpty ? .empty : .open
    }

    private func show(_ next: Content, instead picture: PictureStatus) {
        guard picture != .live, next != content else { return }
        withAnimation(.easeInOut(duration: 0.3)) { content = next }
    }

    private func message(scale: CGFloat, hasSymbol: Bool) -> some View {
        VStack(spacing: 0) {
            if hasSymbol {
                symbol(size: max(56, 78 * scale))
                    .padding(.bottom, 22 * scale)
            }
            Text(content.title)
                .font(.system(size: max(15, 23 * scale), weight: .semibold, design: .rounded))
            Text(content.detail)
                .font(.system(size: max(12, 15.5 * scale)))
                .foregroundStyle(.white.opacity(0.65))
                .lineSpacing(2)
                .padding(.top, 8 * scale)
            if let action = content.action {
                button(action, size: max(12, 15 * scale))
                    .padding(.top, max(14, 22 * scale))
            }
            if content.isProblem {
                Button(tr("Zgłoś problem")) { stage.report(nil) }
                    .buttonStyle(.press)
                    .font(.system(size: max(12, 13.5 * scale), weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.top, max(12, 16 * scale))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func name(of phone: Phone, size: CGFloat) -> some View {
        Button(action: stage.showPhones) {
            HStack(spacing: size * 0.4) {
                Image(systemName: "iphone.gen3")
                Text(phone.label)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: size * 0.7, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(.white)
            .padding(.horizontal, size)
            .padding(.vertical, size * 0.5)
            .background(.white.opacity(0.12), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.press)
        .frame(maxWidth: size * 18)
        .accessibilityLabel(tr("Wybrany iPhone: \(phone.label)"))
        .accessibilityHint(tr("Pokazuje listę Twoich iPhone'ów"))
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
        Button { run(action) } label: {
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
    enum Choice {
        case made
        case open
        case empty
    }

    enum Action: Hashable {
        case settings(SystemSettings)
        case bringBack
        case start
        case choose
        case add

        var title: String {
            switch self {
            case .settings: tr("Otwórz ustawienia")
            case .bringBack: tr("Wróć do iPhone'a")
            case .start: tr("Połącz")
            case .choose: tr("Wybierz")
            case .add: tr("Dodaj iPhone'a")
            }
        }
    }

    func run(_ action: Action) {
        switch action {
        case .settings(let page): page.open()
        case .bringBack: MirrorWindow.bringBack()
        case .start: starter.start()
        case .choose: stage.showPhones()
        case .add: stage.addPhone(nil)
        }
    }

    struct Content: Hashable {
        let symbol: String
        let title: String
        let detail: String
        var action: Action?
        var isWaiting = false
        var isProblem = false

        private static let mac = Host.current().localizedName
        private static var macName: String { mac.map { tr("„\($0)”") } ?? tr("tego Maca") }
        private static var names: SettingNames { .phone }

        init(_ state: PictureStatus, start: MirrorStarter.State = .idle, control: PhoneRemote.State = .off, isLearned: Bool = false, choice: Choice = .made) {
            let canStart = isLearned && control == .ready, problem = AirPlayReceiver.hasWindow ? control : .off
            switch state {
            case .none where choice == .empty:
                symbol = "plus"
                title = tr("Dodaj swojego iPhone'a")
                detail = tr("Wystarczy raz sparować go z\u{00A0}tym Makiem, a\u{00A0}iMirror go zapamięta.")
                action = .add
            case .none where choice == .open:
                symbol = "iphone.gen3"
                title = tr("Wybierz iPhone'a")
                detail = tr("iMirror połączy się z\u{00A0}tym, którego wskażesz.")
                action = .choose
            case .none where start == .starting:
                symbol = "iphone.gen3.radiowaves.left.and.right"
                title = tr("Łączę się z iPhone'em")
                detail = tr("Włączam \(Self.names.mirroring). Przez kilka sekund nie dotykaj iPhone'a.")
                isWaiting = true
            case .none where start == .choosing(.others):
                symbol = "hand.tap"
                title = tr("Wybierz Maca na iPhonie")
                detail = tr("Stuknij na liście \(Self.macName). W\u{00A0}pobliżu jest też inny odbiornik AirPlay, więc iMirror nie wybiera sam.")
                isWaiting = true
            case .none where start == .choosing(.unknown):
                symbol = "hand.tap"
                title = tr("Wybierz Maca na iPhonie")
                detail = tr("Stuknij na liście \(Self.macName). Bez zgody na sieć lokalną iMirror nie wie, czy w\u{00A0}pobliżu nie ma telewizora.")
                action = .settings(.localNetwork)
                isWaiting = true
            case .none where problem == .bluetoothOff:
                symbol = "cursorarrow.slash"
                title = tr("Włącz Bluetooth na Macu")
                detail = tr("Bez niego iMirror nie steruje iPhone'em i\u{00A0}nie włącza obrazu sam.")
                action = .settings(.bluetooth)
            case .none where problem == .bluetoothDenied:
                symbol = "cursorarrow.slash"
                title = tr("Brak zgody na Bluetooth")
                detail = tr("Włącz iMirror w\u{00A0}ustawieniach prywatności. Bez tego nie steruje iPhone'em.")
                action = .settings(.bluetoothAccess)
            case .none where problem == .notPaired:
                symbol = "iphone.gen3.slash"
                title = tr("Sparuj iPhone'a jeszcze raz")
                detail = tr("Nie ma go już na liście urządzeń Bluetooth tego Maca. Sparuj go w\u{00A0}ustawieniach.")
                action = .settings(.bluetooth)
            case .none where start == .failed:
                symbol = "iphone.gen3.slash"
                title = tr("Nie udało się połączyć")
                detail = tr("Odblokuj iPhone'a i\u{00A0}sprawdź, czy ma włączony AssistiveTouch. Możesz też włączyć \(Self.names.mirroring) w\u{00A0}\(Self.names.controls) albo podłączyć kabel.")
                action = canStart ? .start : nil
                isProblem = true
            case .none where canStart:
                symbol = "iphone.gen3"
                title = tr("iPhone jest w\u{00A0}pobliżu")
                detail = tr("Odblokuj go i\u{00A0}kliknij Połącz, a\u{00A0}iMirror włączy obraz.")
                action = .start
            case .none where !AirPlayReceiver.hasWindow:
                symbol = "cable.connector"
                title = tr("Podłącz iPhone'a")
                detail = tr("Podłącz go kablem i\u{00A0}odblokuj. Obraz bez kabla działa od macOS 27.3.")
                isWaiting = true
            case .none:
                symbol = "rectangle.on.rectangle"
                title = tr("Pokaż ekran iPhone'a")
                detail = tr("Na iPhonie otwórz \(Self.names.controls), stuknij \(Self.names.mirroring) i\u{00A0}wybierz \(Self.macName). Możesz też podłączyć go kablem.")
                isWaiting = true
            case .asking(.recording), .blocked(.recording):
                symbol = "rectangle.dashed.badge.record"
                title = tr("Zgoda na obraz")
                detail = tr("iMirror bierze obraz z\u{00A0}okna AirPlay. Włącz go w\u{00A0}ustawieniach nagrywania ekranu i\u{00A0}otwórz ponownie.")
                action = .settings(.recording)
            case .asking:
                symbol = "camera"
                title = tr("Zgoda na aparat")
                detail = tr("Kliknij \(SettingNames.mac.allow) w\u{00A0}okienku o\u{00A0}dostępie do aparatu. macOS traktuje ekran iPhone'a jak aparat.")
                isWaiting = true
            case .blocked:
                symbol = "camera"
                title = tr("Brak zgody na aparat")
                detail = tr("Włącz iMirror w\u{00A0}ustawieniach prywatności. Bez tego macOS nie pokaże ekranu iPhone'a po kablu.")
                action = .settings(.camera)
            case .starting, .live:
                symbol = "iphone"
                title = tr("Łączę się")
                detail = tr("Za chwilę pojawi się ekran iPhone'a.")
                isWaiting = true
            case .paused:
                symbol = "pause.fill"
                title = tr("Obraz wstrzymany")
                detail = tr("Okno AirPlay jest teraz z\u{00A0}boku, więc macOS nie wysyła z\u{00A0}niego obrazu.")
                action = .bringBack
            case .failed(let reason):
                symbol = "exclamationmark.triangle"
                title = tr("Nie widać ekranu")
                detail = reason
                isProblem = true
            }
        }
    }
}
