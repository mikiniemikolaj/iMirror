import AppKit

@MainActor
enum TextKeys {
    private static let actions = [
        "x": #selector(NSText.cut), "c": #selector(NSText.copy(_:)), "v": #selector(NSText.paste), "a": #selector(NSText.selectAll), "z": Selector(("undo:"))
    ]

    static func edit(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown, event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock) == .command,
              let action = actions[event.charactersIgnoringModifiers?.lowercased() ?? ""] else { return false }
        return NSApp.sendAction(action, to: nil, from: nil)
    }
}
