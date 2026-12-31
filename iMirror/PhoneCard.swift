import SwiftUI

struct PhoneCard: View {
    let phone: Phone
    let number: Int
    let detail: String
    let light: Color?
    let isCurrent: Bool
    let scale: CGFloat
    let choose: () -> Void
    let rename: (String) -> Void
    let pick: (PhoneModel?) -> Void
    let remove: () -> Void
    @State private var title = ""
    @State private var isEditing = false
    @State private var isLeaving = false
    @State private var isHovered = false
    @FocusState private var isTyping: Bool

    var body: some View {
        ZStack {
            if isLeaving { farewell.transition(.opacity) } else { card.transition(.opacity) }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 86 * scale)
        .background(.white.opacity(isHovered || isCurrent ? 0.14 : 0.08), in: .rect(cornerRadius: 22 * scale, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22 * scale, style: .continuous).strokeBorder(.white.opacity(isCurrent ? 0.5 : 0), lineWidth: 1.5))
        .onHover { isHovered = $0 }
        .animation(.easeInOut(duration: 0.18), value: isHovered)
        .animation(.easeInOut(duration: 0.2), value: isLeaving)
    }

    private var card: some View {
        HStack(spacing: 14 * scale) {
            PhoneGlyph(shape: phone.model.shape, number: number, height: 60 * scale)
                .frame(width: 32 * scale)
            VStack(alignment: .leading, spacing: 4 * scale) {
                if isEditing { field } else { Text(phone.label).font(.system(size: 17 * scale, weight: .semibold)) }
                HStack(spacing: 6 * scale) {
                    if let light { Circle().fill(light).frame(width: 7 * scale, height: 7 * scale) }
                    Text(detail)
                        .font(.system(size: 13 * scale))
                        .foregroundStyle(.white.opacity(0.62))
                        .minimumScaleFactor(0.7)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            more
        }
        .padding(.leading, 16 * scale)
        .padding(.trailing, 10 * scale)
        .frame(maxHeight: .infinity)
        .contentShape(.rect)
        .onTapGesture { if !isEditing { choose() } }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: tr("Połącz"), choose)
    }

    private var field: some View {
        TextField(tr("Nazwa"), text: $title)
            .textFieldStyle(.plain)
            .font(.system(size: 17 * scale, weight: .semibold))
            .focused($isTyping)
            .onSubmit(finish)
            .onExitCommand { isEditing = false }
            .onChange(of: isTyping) { _, isTyping in if !isTyping { finish() } }
    }

    private var more: some View {
        Menu {
            Button(tr("Zmień nazwę")) {
                title = phone.label
                isEditing = true
                isTyping = true
            }
            Picker(tr("Model"), selection: Binding { phone.pickedModel } set: { pick($0) }) {
                Text(phone.seenModel.map { tr("Rozpoznany sam: \($0.name)") } ?? tr("Rozpoznaj sam")).tag(PhoneModel?.none)
                Divider()
                ForEach(PhoneModel.allCases, id: \.self) { Text($0.name).tag(PhoneModel?.some($0)) }
            }
            .pickerStyle(.menu)
            Button(tr("Usuń z iMirror"), role: .destructive) { isLeaving = true }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 14 * scale, weight: .bold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 34 * scale, height: 34 * scale)
                .contentShape(.circle)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(tr("Więcej"))
    }

    private var farewell: some View {
        HStack(spacing: 10 * scale) {
            Text(tr("Usunąć „\(phone.label)” z\u{00A0}iMirror?"))
                .font(.system(size: 14.5 * scale, weight: .semibold))
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            answer(tr("Usuń"), color: .red, action: remove)
            answer(tr("Zostaw"), color: .white.opacity(0.18)) { isLeaving = false }
        }
        .padding(.horizontal, 16 * scale)
    }

    private func answer(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13 * scale, weight: .semibold))
                .padding(.horizontal, 13 * scale)
                .frame(height: 32 * scale)
                .background(color, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.press)
    }

    private func finish() {
        guard isEditing else { return }
        isEditing = false
        rename(title)
    }
}

struct NewPhoneCard: View {
    let phone: PhoneFinder.Found
    let number: Int
    let scale: CGFloat
    let add: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: add) {
            HStack(spacing: 14 * scale) {
                PhoneGlyph(shape: PhoneModel.standard.shape, number: number, height: 48 * scale)
                    .frame(width: 32 * scale)
                VStack(alignment: .leading, spacing: 3 * scale) {
                    Text(phone.name)
                        .font(.system(size: 16 * scale, weight: .semibold))
                    Text(tr("Sparowany z\u{00A0}tym Makiem"))
                        .font(.system(size: 12.5 * scale))
                        .foregroundStyle(.white.opacity(0.62))
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "plus")
                    .font(.system(size: 13 * scale, weight: .bold))
                    .frame(width: 30 * scale, height: 30 * scale)
                    .background(.white.opacity(0.16), in: .circle)
            }
            .padding(.leading, 16 * scale)
            .padding(.trailing, 12 * scale)
            .frame(height: 70 * scale)
            .background(.white.opacity(isHovered ? 0.12 : 0.05), in: .rect(cornerRadius: 20 * scale, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20 * scale, style: .continuous).strokeBorder(.white.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
            .contentShape(.rect(cornerRadius: 20 * scale))
        }
        .buttonStyle(.press)
        .onHover { isHovered = $0 }
        .accessibilityLabel(tr("Dodaj: \(phone.name)"))
    }
}
