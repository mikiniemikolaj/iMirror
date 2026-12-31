import SwiftUI

struct ReportNotice: View {
    @ObservedObject var reporter: Reporter
    @ObservedObject var update: AppUpdate
    @ObservedObject var stage: PhoneStage
    @ObservedObject var guide: PhoneGuide

    var body: some View {
        NoticeCard(
            isShown: reporter.isShown && !update.isShown && !stage.isListShown && guide.step == nil,
            symbol: "exclamationmark.bubble", title: tr("iMirror się zamknął"), detail: tr("Możesz wysłać raport"),
            action: (tr("Zobacz"), { stage.report(nil) }), close: reporter.hide
        )
    }
}
