import SwiftUI

struct NoticeCard: View {
    let isShown: Bool
    let symbol: String
    let title: String
    let detail: String?
    var isBusy = false
    var action: (title: String, run: () -> Void)?
    var close: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wasShown = false

    static let size = CGSize(width: 340, height: 56)
    private static let narrow: CGFloat = 226
    private static let wide: CGFloat = 300

    var body: some View {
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
        }
        .onChange(of: isShown) { wasShown = isShown }
        .environment(\.colorScheme, .dark)
    }

    private func card(width: CGFloat) -> some View {
        let hasSign = width > Self.wide || action == nil
        return HStack(spacing: 9) {
            if hasSign {
                sign
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.12), in: .circle)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                if let detail {
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .contentTransition(wasShown ? .opacity : .identity)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if let action {
                Button(action: action.run) {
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
            if let close {
                Button(action: close) {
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
        if isBusy {
            ProgressView().controlSize(.small)
        } else {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
        }
    }
}
