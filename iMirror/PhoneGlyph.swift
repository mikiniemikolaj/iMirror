import SwiftUI

struct PhoneGlyph: View {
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
        let shape = PhoneShape.body, unit = height / shape.height, edge = PhoneShape.edge * 1.5 * unit
        RoundedRectangle(cornerRadius: PhoneShape.bodyRadius * unit, style: .continuous)
            .fill(.black)
            .overlay {
                LinearGradient(colors: Self.colors[number % Self.colors.count], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .clipShape(.rect(cornerRadius: PhoneShape.screenRadius * unit * 0.94, style: .continuous))
                    .padding(edge)
            }
            .overlay(alignment: .top) {
                Capsule()
                    .fill(.black)
                    .frame(width: PhoneShape.island.width * unit, height: PhoneShape.island.height * unit)
                    .padding(.top, edge + PhoneShape.island.minY * unit)
            }
            .overlay(RoundedRectangle(cornerRadius: PhoneShape.bodyRadius * unit, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .frame(width: shape.width * unit, height: height)
            .accessibilityHidden(true)
    }
}
