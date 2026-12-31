import SwiftUI

struct ReportView: View {
    @ObservedObject var reporter: Reporter
    @State private var showsDetails = false
    @FocusState private var isWriting: Bool

    static let size = CGSize(width: 440, height: 580)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.13, green: 0.15, blue: 0.36), Color(red: 0.07, green: 0.06, blue: 0.16), .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Group {
                if reporter.state == .sent { thanks } else { writing }
            }
            .padding(.horizontal, 28)
            .transition(.opacity)
        }
        .foregroundStyle(.white)
        .frame(width: Self.size.width, height: Self.size.height)
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
        .animation(.spring(duration: 0.4, bounce: 0.12), value: showsDetails)
        .animation(.easeInOut(duration: 0.25), value: reporter.state)
    }

    private var writing: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(tr("Zgłoś problem"))
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                Text(reporter.crash == nil ? tr("Opisz, co się stało. Zgłoszenie trafi do autora iMirror przez Formularze Google.") : tr("iMirror nagle się zamknął. Raport o tym jest w\u{00A0}danych technicznych, a\u{00A0}Ty możesz dopisać, co się wtedy działo."))
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 46)
            .padding(.bottom, 4)
            TextEditor(text: $reporter.problem)
                .font(.system(size: 13.5))
                .scrollContentBackground(.hidden)
                .scrollIndicators(.never)
                .focused($isWriting)
                .padding(.horizontal, 9)
                .padding(.vertical, 11)
                .overlay(alignment: .topLeading) {
                    if reporter.problem.isEmpty {
                        Text(tr("Na przykład: klikam Połącz i\u{00A0}nic się nie dzieje."))
                            .font(.system(size: 13.5))
                            .foregroundStyle(.white.opacity(0.35))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .allowsHitTesting(false)
                    }
                }
                .background(.white.opacity(0.08), in: .rect(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(isWriting ? 0.3 : 0.12)))
                .frame(minHeight: 92)
                .accessibilityLabel(tr("Opis problemu"))
            TextField(text: $reporter.contact, prompt: Text(tr("Twój e-mail, jeśli chcesz odpowiedzi")).foregroundStyle(.white.opacity(0.35))) { Text(tr("Twój e-mail")) }
                .textFieldStyle(.plain)
                .font(.system(size: 13.5))
                .padding(.horizontal, 14)
                .frame(height: 40)
                .background(.white.opacity(0.08), in: .rect(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.12)))
            technical
                .layoutPriority(1)
            if reporter.state == .failed {
                Label(tr("Nie udało się wysłać. Sprawdź internet i\u{00A0}ponów albo wyślij z\u{00A0}przeglądarki."), systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
            buttons
                .padding(.bottom, 24)
        }
        .onAppear { isWriting = true }
    }

    private var technical: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Toggle(isOn: $reporter.includesDetails) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(tr("Dołącz dane techniczne"))
                            .font(.system(size: 13, weight: .medium))
                        Text(tr("Bez obrazu, nazwy i\u{00A0}adresu iPhone'a."))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                .toggleStyle(.checkbox)
                Spacer()
                Button(showsDetails ? tr("Ukryj") : tr("Pokaż")) { showsDetails.toggle() }
                    .buttonStyle(.press)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }
            if showsDetails {
                ScrollView {
                    Text(reporter.details)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.white.opacity(reporter.includesDetails ? 0.75 : 0.3))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                }
                .frame(minHeight: 60, maxHeight: 158)
                .background(.black.opacity(0.35), in: .rect(cornerRadius: 10, style: .continuous))
                .transition(.opacity)
            }
        }
        .padding(12)
        .background(.white.opacity(0.06), in: .rect(cornerRadius: 14, style: .continuous))
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            if reporter.state == .failed {
                button(tr("Wyślij z\u{00A0}przeglądarki"), isMain: false, action: reporter.sendInBrowser)
            } else {
                button(tr("Anuluj"), isMain: false, action: reporter.close)
            }
            button(reporter.state == .failed ? tr("Ponów") : tr("Wyślij"), isMain: true, action: reporter.send)
                .keyboardShortcut(.return)
                .disabled(!reporter.canSend)
                .opacity(reporter.canSend || reporter.state == .sending ? 1 : 0.4)
        }
    }

    private var thanks: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: "checkmark")
                .font(.system(size: 34, weight: .medium))
                .frame(width: 82, height: 82)
                .background(.green.gradient, in: .circle)
                .padding(.bottom, 22)
            Text(tr("Dziękuję, wysłane"))
                .font(.system(size: 25, weight: .bold, design: .rounded))
            Text(reporter.contact.isEmpty ? tr("Zgłoszenie jest już u\u{00A0}autora iMirror.") : tr("Zgłoszenie jest już u\u{00A0}autora iMirror. Może odpisać na podany e-mail."))
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.68))
                .padding(.top, 8)
            Spacer()
            button(tr("Zamknij"), isMain: true, action: reporter.close)
                .padding(.bottom, 24)
        }
        .multilineTextAlignment(.center)
    }

    private func button(_ title: String, isMain: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                if isMain, reporter.state == .sending { ProgressView().controlSize(.small).environment(\.colorScheme, .light) } else { Text(title) }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(isMain ? .black : .white)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(isMain ? AnyShapeStyle(.white) : AnyShapeStyle(.white.opacity(0.13)), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.press)
    }
}
