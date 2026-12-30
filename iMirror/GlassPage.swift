import SwiftUI

struct GlassPage<Content: View>: View {
    let isShown: Bool
    let shape: PhoneShape
    @ViewBuilder let content: (CGFloat) -> Content

    var body: some View {
        GeometryReader { place in
            let short = min(place.size.width, place.size.height), long = max(place.size.width, place.size.height)
            let size = min(short / PhoneShape.page.width, long / PhoneShape.page.height)
            ZStack {
                if isShown {
                    LinearGradient(
                        colors: [Color(red: 0.13, green: 0.15, blue: 0.36), Color(red: 0.07, green: 0.06, blue: 0.16), .black],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    content(max(size, 0.6))
                        .frame(maxWidth: PhoneShape.page.width * max(size, 0.6))
                }
            }
            .foregroundStyle(.white)
            .frame(width: place.size.width, height: place.size.height)
            .clipShape(.rect(cornerRadius: shape.radius * short / shape.screen.width, style: .continuous))
        }
        .environment(\.colorScheme, .dark)
    }
}

struct GlassButton: View {
    let title: String
    var isMain = true
    let scale: CGFloat
    let action: () -> Void

    var body: some View {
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

struct GlassLink: View {
    let title: String
    let scale: CGFloat
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(.press)
            .font(.system(size: 13.5 * scale, weight: .medium))
            .foregroundStyle(.white.opacity(0.6))
    }
}
