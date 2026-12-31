import SwiftUI

struct UpdateNotice: View {
    @ObservedObject var update: AppUpdate
    @ObservedObject var stage: PhoneStage
    @ObservedObject var guide: PhoneGuide

    var body: some View {
        NoticeCard(
            isShown: update.isShown && !stage.isListShown && guide.step == nil,
            symbol: update.state.symbol, title: update.state.title, detail: detail, isBusy: update.isBusy,
            action: action, close: update.isBusy ? nil : { update.hide() }
        )
        .animation(.easeInOut(duration: 0.2), value: update.state)
    }

    private var action: (title: String, run: () -> Void)? {
        guard let action = update.action else { return nil }
        return (action.title, { update.act() })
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
