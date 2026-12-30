import SwiftUI

struct MovieBadge: View {
    @ObservedObject var stage: PhoneStage
    @ObservedObject var shots: PhoneShots

    var body: some View {
        let isShown = shots.started != nil && !stage.isBarShown
        HStack(spacing: 7) {
            Circle()
                .fill(.red)
                .frame(width: 8, height: 8)
            MovieTime(started: shots.started)
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(BarBackground())
        .clipShape(.capsule)
        .overlay(Capsule().strokeBorder(.primary.opacity(0.14)))
        .shadow(color: .black.opacity(0.22), radius: 7, y: 2)
        .opacity(isShown ? 1 : 0)
        .animation(.easeInOut(duration: 0.2), value: isShown)
        .allowsHitTesting(false)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct MovieTime: View {
    let started: Date?

    var body: some View {
        TimelineView(.periodic(from: started ?? .now, by: 1)) { moment in
            let seconds = Int(max(moment.date.timeIntervalSince(started ?? moment.date), 0))
            Text(String(format: "%d:%02d", seconds / 60, seconds % 60))
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
        }
    }
}
