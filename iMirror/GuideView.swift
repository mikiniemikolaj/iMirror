import SwiftUI

struct GuideView: View {
    @ObservedObject var guide: PhoneGuide
    @ObservedObject var remote: PhoneRemote
    @ObservedObject var screen: PhoneScreen
    @ObservedObject var starter: MirrorStarter

    var body: some View {
        GeometryReader { place in
            let scale = max(place.size.width / PhoneShape.screen.width, 0.6)
            ZStack {
                if let step = guide.step {
                    background
                    page(GuidePage(step), step: step, scale: scale)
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
            .frame(width: place.size.width, height: place.size.height)
            .clipShape(.rect(cornerRadius: PhoneShape.screenRadius * place.size.width / PhoneShape.screen.width, style: .continuous))
        }
        .environment(\.colorScheme, .dark)
    }

    private var background: some View {
        LinearGradient(
            colors: [Color(red: 0.13, green: 0.15, blue: 0.36), Color(red: 0.07, green: 0.06, blue: 0.16), .black],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func progress(_ step: PhoneGuide.Step, scale: CGFloat) -> some View {
        HStack(spacing: 5 * scale) {
            ForEach(PhoneGuide.Step.allCases, id: \.self) { item in
                Capsule()
                    .fill(.white.opacity(item.rawValue <= step.rawValue ? 0.9 : 0.22))
                    .frame(width: (item == step ? 24 : 10) * scale, height: 4 * scale)
            }
        }
    }

    private func page(_ page: GuidePage, step: PhoneGuide.Step, scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: guide.isDone(step) ? "checkmark" : page.symbol)
                .font(.system(size: 34 * scale, weight: .medium))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 82 * scale, height: 82 * scale)
                .background(guide.isDone(step) ? AnyShapeStyle(.green.gradient) : AnyShapeStyle(.white.opacity(0.12)), in: .circle)
            Text(page.title)
                .font(.system(size: 25 * scale, weight: .bold, design: .rounded))
                .padding(.top, 22 * scale)
            Text(detail(of: page, step: step))
                .font(.system(size: 15 * scale))
                .foregroundStyle(.white.opacity(0.68))
                .lineSpacing(2)
                .padding(.top, 9 * scale)
            if !page.steps.isEmpty { list(page.steps, scale: scale).padding(.top, 22 * scale) }
            Spacer()
            if let settings = page.settings, !guide.isDone(step) {
                button("Otwórz ustawienia Maca", isMain: page.isOptional, scale: scale) { settings.open() }
                    .padding(.bottom, 10 * scale)
            }
            if let action = page.action, !guide.isDone(step) {
                button(starter.state == .learning ? "Szukam przycisku…" : action, isMain: true, scale: scale, action: guide.learn)
                    .disabled(starter.isBusy || screen.state != .live || remote.state != .ready)
                    .padding(.bottom, 10 * scale)
            }
            button(guide.isDone(step) && page.isOptional ? "Dalej" : page.next, isMain: !page.isOptional || guide.isDone(step), scale: scale, action: guide.next)
            Button(step == .welcome ? "Pomiń przewodnik" : "Wstecz", action: step == .welcome ? guide.end : guide.back)
                .buttonStyle(.press)
                .font(.system(size: 13.5 * scale, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
                .opacity(step == .ready ? 0 : 1)
                .padding(.top, 14 * scale)
                .padding(.bottom, 40 * scale)
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(.horizontal, 28 * scale)
    }

    private func detail(of page: GuidePage, step: PhoneGuide.Step) -> String {
        guard step == .starting else { return page.detail }
        if guide.isDone(step) { return "Od teraz wystarczy odblokować iPhone'a i\u{00A0}otworzyć iMirror, a\u{00A0}obraz włączy się sam." }
        if screen.state != .live || remote.state != .ready { return "Najpierw włącz obraz z\u{00A0}iPhone'a, a\u{00A0}potem wróć do tego kroku." }
        return switch starter.state {
        case .ignored: "iPhone nie reaguje na mysz. Włącz na nim AssistiveTouch: Settings, Accessibility, Touch, a\u{00A0}potem spróbuj\u{00A0}ponownie."
        case .unseen: "Nie widzę przycisku Screen Mirroring. Dodaj go na pierwszej stronie Control Center i\u{00A0}spróbuj\u{00A0}ponownie."
        default: page.detail
        }
    }

    private func list(_ steps: [String], scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, text in
                HStack(alignment: .firstTextBaseline, spacing: 11 * scale) {
                    Text("\(index + 1)")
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

    private func button(_ title: String, isMain: Bool, scale: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16 * scale, weight: .semibold))
                .foregroundStyle(isMain ? .black : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 46 * scale)
                .background(isMain ? AnyShapeStyle(.white) : AnyShapeStyle(.white.opacity(0.13)), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.press)
    }
}
