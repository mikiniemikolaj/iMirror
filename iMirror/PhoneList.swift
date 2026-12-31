import SwiftUI

struct PhoneList: View {
    @ObservedObject var stage: PhoneStage
    @ObservedObject var book: PhoneBook
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var remote: PhoneRemote

    private static let rest = 3.0

    var body: some View {
        GlassPage(isShown: stage.isListShown, shape: screen.shape) { scale in
            VStack(spacing: 0) {
                Text(tr("Twoje iPhone'y"))
                    .font(.system(size: 27 * scale, weight: .bold, design: .rounded))
                    .padding(.top, 84 * scale)
                Text(book.phones.isEmpty ? tr("Nie masz jeszcze zapisanego iPhone'a.") : tr("Kliknij tego, z\u{00A0}którym chcesz się połączyć."))
                    .font(.system(size: 15 * scale))
                    .foregroundStyle(.white.opacity(0.68))
                    .padding(.top, 7 * scale)
                if book.phones.isEmpty, book.others.isEmpty {
                    PhoneGlyph(shape: PhoneModel.standard.shape, number: 0, height: 190 * scale)
                        .shadow(color: .black.opacity(0.4), radius: 24 * scale, y: 12 * scale)
                        .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        cards(scale: scale)
                            .padding(.vertical, 22 * scale)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.never)
                }
                GlassButton(title: tr("Dodaj iPhone'a"), scale: scale) { stage.addPhone(nil) }
                GlassLink(title: tr("Zamknij"), scale: scale) { stage.hidePhones() }
                    .padding(.top, 14 * scale)
                    .padding(.bottom, 40 * scale)
            }
            .padding(.horizontal, 24 * scale)
            .task { await look() }
        }
        .animation(.spring(duration: 0.4, bounce: 0.12), value: stage.isListShown)
        .animation(.spring(duration: 0.4, bounce: 0.15), value: book.phones)
        .animation(.spring(duration: 0.4, bounce: 0.15), value: book.others)
    }

    private func cards(scale: CGFloat) -> some View {
        VStack(spacing: 10 * scale) {
            ForEach(Array(book.phones.enumerated()), id: \.element.id) { index, phone in
                let isCurrent = phone.id == book.current, state = isCurrent ? state : past(of: phone)
                PhoneCard(
                    phone: phone, number: index, detail: state.detail, light: state.light, isCurrent: isCurrent, scale: scale,
                    choose: { stage.choose(phone.id) }, rename: { book.rename(phone.id, to: $0) }, pick: { book.choose($0, for: phone.id) }, remove: { stage.remove(phone.id) }
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            if !book.others.isEmpty {
                Text(tr("Możesz też dodać"))
                    .font(.system(size: 13 * scale, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 6 * scale)
                    .padding(.top, 12 * scale)
                ForEach(Array(book.others.enumerated()), id: \.element) { index, phone in
                    NewPhoneCard(phone: phone, number: book.phones.count + index, scale: scale) { stage.addPhone(phone) }
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
        }
    }

    private var state: (detail: String, light: Color?) {
        switch (screen.state, remote.state) {
        case (.live, .ready): (tr("Połączony"), .green)
        case (.live, _): (tr("Widać ekran, sterowanie się łączy"), .orange)
        case (_, .ready): (tr("W\u{00A0}pobliżu, czeka na obraz"), .green)
        case (_, .notPaired): (tr("Sparuj go z\u{00A0}tym Makiem"), .red)
        case (_, .bluetoothOff): (tr("Bluetooth na Macu jest wyłączony"), .red)
        case (_, .bluetoothDenied), (_, .askingForBluetooth): (tr("Brak zgody na Bluetooth"), .red)
        case (_, .connecting): (remote.isAway ? tr("Poza zasięgiem") : tr("Łączę się…"), .orange)
        case (_, .off): (tr("Wybrany"), nil)
        }
    }

    private func past(of phone: Phone) -> (detail: String, light: Color?) {
        if screen.guests.contains(where: { $0.cable == phone.cable }) { return (tr("Podłączony kablem"), .blue) }
        guard let date = phone.usedAt else { return (tr("Jeszcze niepołączony"), nil) }
        let style = Date.RelativeFormatStyle(presentation: .named, locale: AppLanguage.shared.current.locale)
        return (-date.timeIntervalSinceNow < 60 ? tr("Ostatnio przed chwilą") : tr("Ostatnio \(date.formatted(style))"), nil)
    }

    private func look() async {
        while !Task.isCancelled {
            await book.look()
            try? await Task.sleep(for: .seconds(Self.rest))
        }
    }
}
