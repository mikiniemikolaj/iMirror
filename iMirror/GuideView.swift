import SwiftUI

struct GuideView: View {
    @ObservedObject var guide: PhoneGuide
    @ObservedObject var remote: PhoneRemote
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var starter: MirrorStarter
    @ObservedObject var book: PhoneBook

    private static let top: CGFloat = 86

    var body: some View {
        GlassPage(isShown: guide.step != nil, shape: screen.shape) { scale in
            if let step = guide.step {
                page(GuidePage(step, isChoice: !guide.choices.isEmpty, isMacMissing: guide.isMacMissing, names: guide.names), step: step, scale: scale)
                    .id(step)
                    .transition(.asymmetric(insertion: .offset(x: 26).combined(with: .opacity), removal: .offset(x: -26).combined(with: .opacity)))
                VStack {
                    progress(step, scale: scale)
                        .padding(.top, 68 * scale)
                    Spacer()
                }
            }
        }
        .animation(.spring(duration: 0.45, bounce: 0.12), value: guide.step)
        .animation(.spring(duration: 0.35, bounce: 0.12), value: guide.choices)
    }

    private func progress(_ step: PhoneGuide.Step, scale: CGFloat) -> some View {
        HStack(spacing: 5 * scale) {
            ForEach(guide.steps, id: \.self) { item in
                Capsule()
                    .fill(.white.opacity(item.rawValue <= step.rawValue ? 0.9 : 0.22))
                    .frame(width: (item == step ? 24 : 10) * scale, height: 4 * scale)
            }
        }
    }

    private func page(_ page: GuidePage, step: PhoneGuide.Step, scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: Self.top * scale)
            ViewThatFits(in: .vertical) {
                middle(of: page, step: step, scale: scale, hasSymbol: true)
                middle(of: page, step: step, scale: scale, hasSymbol: false)
                ScrollView { middle(of: page, step: step, scale: scale, hasSymbol: false) }
                    .scrollIndicators(.never)
            }
            .layoutPriority(1)
            Spacer(minLength: 14 * scale)
            if let settings = page.settings, !guide.isDone(step) {
                GlassButton(title: page.settingsTitle, isMain: page.isOptional || guide.isAdding && step != .mirroring, scale: scale) {
                    if step == .mirroring { guide.missMac() }
                    settings.open()
                }
                    .padding(.bottom, 10 * scale)
            }
            if let action = page.action, !guide.isDone(step) {
                GlassButton(title: starter.state == .learning ? tr("Szukam przycisku…") : action, scale: scale, action: step == .pairing ? guide.pairAnother : guide.learn)
                    .disabled(step == .starting && (starter.isBusy || screen.state != .live || remote.state != .ready))
                    .padding(.bottom, 10 * scale)
            }
            if !guide.isAdding, guide.choices.isEmpty {
                GlassButton(title: guide.isDone(step) && page.isOptional ? tr("Dalej") : page.next, isMain: !page.isOptional || guide.isDone(step), scale: scale, action: guide.next)
            }
            GlassLink(title: step == .welcome ? tr("Pomiń przewodnik") : guide.isAdding ? tr("Anuluj") : tr("Wstecz"), scale: scale, action: step == .welcome || guide.isAdding ? guide.end : guide.back)
                .opacity(step == .ready ? 0 : 1)
                .padding(.top, 14 * scale)
                .padding(.bottom, 40 * scale)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 28 * scale)
    }

    private func middle(of page: GuidePage, step: PhoneGuide.Step, scale: CGFloat, hasSymbol: Bool) -> some View {
        VStack(spacing: 0) {
            if hasSymbol {
                Image(systemName: guide.isDone(step) ? "checkmark" : page.symbol)
                    .font(.system(size: 34 * scale, weight: .medium))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 82 * scale, height: 82 * scale)
                    .background(guide.isDone(step) ? AnyShapeStyle(.green.gradient) : AnyShapeStyle(.white.opacity(0.12)), in: .circle)
                    .padding(.bottom, 22 * scale)
            }
            Text(page.title)
                .font(.system(size: 25 * scale, weight: .bold, design: .rounded))
            Text(detail(of: page, step: step))
                .font(.system(size: 15 * scale))
                .foregroundStyle(.white.opacity(0.68))
                .lineSpacing(2)
                .padding(.top, 9 * scale)
            if !page.steps.isEmpty {
                list(page.steps, scale: scale)
                    .padding(.top, 22 * scale)
                if guide.canSwitchNames {
                    GlassLink(title: guide.names.isPolish ? tr("Mam iPhone'a po angielsku") : tr("Mam iPhone'a po polsku"), scale: scale, action: guide.switchNames)
                        .padding(.top, 13 * scale)
                }
            }
            if !guide.choices.isEmpty { choices(scale: scale).padding(.top, 22 * scale) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func detail(of page: GuidePage, step: PhoneGuide.Step) -> String {
        guard step == .starting else { return page.detail }
        if guide.isDone(step) { return tr("Od teraz wystarczy odblokować iPhone'a i\u{00A0}otworzyć iMirror, a\u{00A0}obraz włączy się sam.") }
        if screen.state != .live || remote.state != .ready { return tr("Najpierw włącz obraz z\u{00A0}iPhone'a, a\u{00A0}potem wróć do tego kroku.") }
        return switch starter.state {
        case .ignored: tr("iPhone nie reaguje na mysz. Włącz na nim AssistiveTouch: \(guide.names.settings), \(guide.names.accessibility), \(guide.names.touch), a\u{00A0}potem spróbuj\u{00A0}ponownie.")
        case .unseen: tr("Nie widzę przycisku \(guide.names.mirroring). Dodaj go na pierwszej stronie \(guide.names.controls) i\u{00A0}spróbuj\u{00A0}ponownie.")
        default: page.detail
        }
    }

    private func list(_ steps: [String], scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, text in
                HStack(alignment: .firstTextBaseline, spacing: 11 * scale) {
                    Text(verbatim: "\(index + 1)")
                        .font(.system(size: 12.5 * scale, weight: .bold, design: .rounded))
                        .frame(width: 23 * scale, height: 23 * scale)
                        .background(.white.opacity(0.16), in: .circle)
                    Text(.init(text))
                        .font(.system(size: 15 * scale))
                        .multilineTextAlignment(.leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(17 * scale)
        .background(.white.opacity(0.08), in: .rect(cornerRadius: 20 * scale, style: .continuous))
    }

    private func choices(scale: CGFloat) -> some View {
        VStack(spacing: 10 * scale) {
            ForEach(Array(guide.choices.enumerated()), id: \.element) { index, phone in
                NewPhoneCard(phone: phone, number: book.phones.count + index, scale: scale) { guide.take(phone) }
            }
        }
    }
}
