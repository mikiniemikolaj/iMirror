import SwiftUI

struct StatusPanel: View {
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var remote: PhoneRemote
    @ObservedObject var stage: PhoneStage
    @ObservedObject var sound: PhoneSound
    @ObservedObject var shots: PhoneShots
    @ObservedObject var starter: MirrorStarter
    @ObservedObject var book: PhoneBook
    @ObservedObject var update: AppUpdate
    let open: () -> Void
    let report: () -> Void
    @State private var startsAtLogin = LoginItem.isOn

    var body: some View {
        let summary = StatusSummary(picture: screen.state, control: remote.state, isIgnored: remote.isIgnored)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 11) {
                Image(systemName: summary.symbol)
                    .font(.system(size: 19, weight: .medium))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 40, height: 40)
                    .background(.primary.opacity(0.08), in: .rect(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(summary.title)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                    Text(summary.detail)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
            }
            VStack(spacing: 7) {
                if let phone = book.phone { choice(of: phone) }
                row(tr("Obraz"), summary.picture)
                row(tr("Sterowanie"), summary.control)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.primary.opacity(0.05), in: .rect(cornerRadius: 12, style: .continuous))
            if update.release != nil { news }
            Button(action: open) {
                Text(stage.isOpen ? tr("Pokaż iPhone'a") : tr("Otwórz iMirror"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
                    .background(.tint, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.press)
            if screen.state == .live { tools }
            Divider()
            if starter.isLearned { choice(tr("Łącz z iPhone'em po otwarciu"), isOn: $starter.isOn) }
            choice(tr("Uruchamiaj przy logowaniu"), isOn: $startsAtLogin)
            HStack {
                Button(tr("Zgłoś problem")) { report() }
                Spacer()
                Button(tr("Zakończ")) { NSApp.terminate(nil) }
            }
            .buttonStyle(.press)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 280)
        .animation(.spring(duration: 0.3), value: summary)
        .onChange(of: startsAtLogin) { _, isOn in
            LoginItem.isOn = isOn
            startsAtLogin = LoginItem.isOn
        }
        .onAppear { startsAtLogin = LoginItem.isOn }
    }

    private var news: some View {
        Button(action: update.act) {
            HStack(spacing: 8) {
                if update.isBusy {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: update.state.symbol)
                        .font(.system(size: 11, weight: .semibold))
                }
                Text([update.state.title, update.state == .available ? update.release?.version.description : nil].compactMap { $0 }.joined(separator: " "))
                    .fontWeight(.medium)
                Spacer(minLength: 0)
                if let action = update.action {
                    Text(action.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                }
            }
            .font(.system(size: 12))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(.tint.opacity(0.12), in: .rect(cornerRadius: 12, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .disabled(update.action == nil)
    }

    private var tools: some View {
        HStack {
            ForEach(PhoneButton.allCases, id: \.self) { button in
                IconButton(symbol: button.symbol, label: button.title) { stage.push(button) }
                    .disabled(remote.state != .ready)
                Spacer()
            }
            IconButton(symbol: "camera.fill", label: tr("Zrób zrzut ekranu"), action: shots.takePicture)
            Spacer()
            IconButton(
                symbol: shots.started == nil ? "record.circle" : "stop.circle.fill",
                label: shots.started == nil ? tr("Nagrywaj ekran") : tr("Zakończ nagrywanie"),
                color: shots.started == nil ? .primary : .red,
                action: shots.toggleMovie
            )
            Spacer()
            IconButton(
                symbol: sound.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                label: sound.isMuted ? tr("Włącz dźwięk") : tr("Wycisz dźwięk"),
                action: sound.toggle
            )
        }
    }

    private func choice(_ name: String, isOn: Binding<Bool>) -> some View {
        Toggle(name, isOn: isOn)
            .toggleStyle(.switch)
            .controlSize(.mini)
            .font(.system(size: 11.5))
    }

    private func choice(of phone: Phone) -> some View {
        Button {
            open()
            stage.showPhones()
        } label: {
            HStack(spacing: 5) {
                Text(phone.label)
                    .fontWeight(.medium)
                Spacer()
                Text(tr("Zmień"))
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(.secondary, .secondary)
            .lineLimit(1)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .font(.system(size: 12))
        .help(tr("Wybierz albo dodaj iPhone'a"))
    }

    private func row(_ name: String, _ part: StatusSummary.Part) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(part.color)
                .frame(width: 7, height: 7)
            Text(name)
            Spacer()
            Text(part.text)
                .foregroundStyle(.secondary)
        }
        .font(.system(size: 12))
    }
}
