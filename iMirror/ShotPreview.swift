import SwiftUI

struct ShotPreview: View {
    @ObservedObject var shots: PhoneShots
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
            if let shot = shots.last {
                picture(shot)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.45, bounce: 0.2), value: shots.last)
    }

    private func picture(_ shot: PhoneShots.Shot) -> some View {
        Image(nsImage: shot.image)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .overlay {
                if shot.isMovie {
                    Image(systemName: "play.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(11)
                        .background(.black.opacity(0.45), in: .circle)
                }
            }
            .clipShape(.rect(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(.white, lineWidth: 3))
            .shadow(color: .black.opacity(0.4), radius: 9, y: 4)
            .padding(12)
            .onHover(perform: shots.keep)
            .onTapGesture { open(shot) }
            .onDrag { NSItemProvider(contentsOf: shot.place) ?? NSItemProvider() }
            .contextMenu {
                Button(tr("Otwórz")) { open(shot) }
                Button(tr("Pokaż w Finderze")) { NSWorkspace.shared.activateFileViewerSelecting([shot.place]) }
                Button(tr("Kopiuj")) { copy(shot) }
                Divider()
                Button(tr("Przenieś do Kosza"), role: .destructive) { shots.remove(shot) }
            }
            .help(shot.isMovie ? tr("Kliknij, żeby otworzyć nagranie, albo przeciągnij je do innej aplikacji") : tr("Kliknij, żeby otworzyć zrzut, albo przeciągnij go do innej aplikacji"))
            .accessibilityLabel(shot.isMovie ? tr("Nagranie") : tr("Zrzut ekranu"))
    }

    private func open(_ shot: PhoneShots.Shot) {
        NSWorkspace.shared.open(shot.place)
        shots.hide()
    }

    private func copy(_ shot: PhoneShots.Shot) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects(shot.isMovie ? [shot.place as NSURL] : [shot.image, shot.place as NSURL])
    }
}
