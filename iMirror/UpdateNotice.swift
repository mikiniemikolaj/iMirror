import SwiftUI

struct UpdateNotice: View {
    @ObservedObject var update: AppUpdate
    @ObservedObject var stage: PhoneStage
    @ObservedObject var guide: PhoneGuide
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let size = CGSize(width: 340, height: 56)
    private static let narrow: CGFloat = 226
    private static let wide: CGFloat = 300

    var body: some View {
        let isShown = update.isShown && !stage.isListShown && guide.step == nil
        GeometryReader { place in
            let scale = min(place.size.width / Self.narrow, 1)
            card(width: place.size.width / scale)
                .scaleEffect(scale, anchor: .top)
                .frame(width: place.size.width, height: place.size.height, alignment: .top)
                .scaleEffect(isShown || reduceMotion ? 1 : 0.9, anchor: .top)
                .offset(y: isShown || reduceMotion ? 0 : -16)
                .opacity(isShown ? 1 : 0)
                .allowsHitTesting(isShown)
                .animation(.spring(duration: 0.45, bounce: 0.25), value: isShown)
                .animation(.easeInOut(duration: 0.2), value: update.state)
        }
        .environment(\.colorScheme, .dark)
    }

    private func card(width: CGFloat) -> some View {
        let hasSign = width > Self.wide || update.action == nil
        return HStack(spacing: 9) {
            if hasSign {
                sign
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.12), in: .circle)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(update.state.title)
                    .font(.system(size: 12.5, weight: .semibold))
                if let detail {
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if let action = update.action {
                Button(action: update.act) {
                    Text(action.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .frame(height: 29)
                        .background(.white, in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.press)
                .fixedSize()
            }
            if !update.isBusy {
                Button(action: update.hide) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(width: 20, height: 30)
                        .contentShape(.rect)
                }
                .buttonStyle(.press)
                .accessibilityLabel(tr("Zamknij"))
            }
        }
        .foregroundStyle(.white)
        .padding(.leading, hasSign ? 8 : 18)
        .padding(.trailing, 8)
        .frame(width: width, height: Self.size.height - 6)
        .background(Color(red: 0.11, green: 0.11, blue: 0.16).opacity(0.97), in: .capsule(style: .circular))
        .overlay(Capsule(style: .circular).strokeBorder(.white.opacity(0.16)))
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }

    @ViewBuilder private var sign: some View {
        if update.isBusy {
            ProgressView().controlSize(.small)
        } else {
            Image(systemName: update.state.symbol)
                .font(.system(size: 15, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
        }
    }

    private var detail: String? {
        switch update.state {
        case .available: update.release.map { "iMirror \(update.version) → \($0.version)" }
        case .current, .installed, .idle: tr("Wersja \(update.version)")
        case .waiting: tr("Gdy skończysz nagrywać")
        case .failed(.search), .failed(.offline): tr("Sprawdź internet")
        case .failed: tr("Nic nie zmieniłem")
        case .checking, .loading, .installing: nil
        }
    }
}

extension AppUpdate.State {
    var symbol: String {
        switch self {
        case .failed: "exclamationmark.triangle.fill"
        case .current, .installed, .idle: "checkmark"
        case .available, .checking, .loading, .waiting, .installing: "arrow.down"
        }
    }

    var title: String {
        switch self {
        case .checking: tr("Sprawdzam aktualizacje…")
        case .available: tr("Nowa wersja")
        case .loading: tr("Pobieram nową wersję…")
        case .waiting: tr("Zainstaluję nową wersję")
        case .installing: tr("Instaluję, zaraz wracam…")
        case .installed: tr("iMirror zaktualizowany")
        case .current, .idle: tr("Masz najnowszą wersję")
        case .failed(.search): tr("Nie udało się sprawdzić")
        case .failed(.offline): tr("Błąd pobierania")
        case .failed(.damaged): tr("Uszkodzony plik")
        case .failed(.foreign): tr("Plik z obcym podpisem")
        case .failed(.needsNewerSystem): tr("Potrzebny nowszy macOS")
        case .failed(.locked): tr("Błąd instalacji")
        }
    }
}

extension AppUpdate.Action {
    var title: String {
        switch self {
        case .install: tr("Aktualizuj")
        case .again: tr("Ponów")
        case .page: tr("Pobierz")
        }
    }
}
