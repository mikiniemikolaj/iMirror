import SwiftUI

struct IconButton: View {
    let symbol: String
    let label: String
    var color = Color.primary
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(color.opacity(0.75))
                .frame(width: 26, height: 26)
                .background(.primary.opacity(isHovered ? 0.18 : 0.08), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}
