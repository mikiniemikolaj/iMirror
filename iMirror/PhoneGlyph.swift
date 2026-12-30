import SwiftUI

struct PhoneGlyph: View {
    let shape: PhoneShape
    let number: Int
    let height: CGFloat

    private static let colors: [[Color]] = [
        [Color(red: 0.36, green: 0.55, blue: 1), Color(red: 0.55, green: 0.3, blue: 0.95)],
        [Color(red: 1, green: 0.6, blue: 0.35), Color(red: 0.95, green: 0.27, blue: 0.5)],
        [Color(red: 0.25, green: 0.85, blue: 0.7), Color(red: 0.1, green: 0.5, blue: 0.85)],
        [Color(red: 1, green: 0.82, blue: 0.4), Color(red: 0.98, green: 0.48, blue: 0.24)],
        [Color(red: 0.93, green: 0.52, blue: 0.95), Color(red: 0.42, green: 0.32, blue: 0.95)],
        [Color(red: 0.62, green: 0.88, blue: 0.4), Color(red: 0.1, green: 0.62, blue: 0.5)]
    ]

    var body: some View {
        let unit = height / shape.body.height, side = max(shape.edge.width, 18) * unit, end = max(shape.edge.height, 18) * unit
        RoundedRectangle(cornerRadius: shape.bodyRadius * unit, style: .continuous)
            .fill(.black)
            .overlay {
                LinearGradient(colors: Self.colors[number % Self.colors.count], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .clipShape(.rect(cornerRadius: shape.radius * unit * 0.94, style: .continuous))
                    .padding(.horizontal, side)
                    .padding(.vertical, end)
            }
            .overlay(alignment: .top) { cutout(unit).padding(.top, end) }
            .overlay(alignment: .bottom) {
                if shape.hasHomeButton {
                    Circle()
                        .strokeBorder(.white.opacity(0.4), lineWidth: 1)
                        .frame(width: end * 0.6, height: end * 0.6)
                        .padding(.bottom, end * 0.2)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: shape.bodyRadius * unit, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .frame(width: shape.body.width * unit, height: height)
            .accessibilityHidden(true)
    }

    @ViewBuilder private func cutout(_ unit: CGFloat) -> some View {
        switch shape.cutout {
        case .island(let top):
            Capsule()
                .fill(.black)
                .frame(width: 126 * unit, height: 37 * unit)
                .padding(.top, top * unit)
        case .notch(let width, let height):
            UnevenRoundedRectangle(bottomLeadingRadius: height * 0.6 * unit, bottomTrailingRadius: height * 0.6 * unit)
                .fill(.black)
                .frame(width: width * unit, height: height * unit)
        case .homeButton, .none:
            EmptyView()
        }
    }
}
