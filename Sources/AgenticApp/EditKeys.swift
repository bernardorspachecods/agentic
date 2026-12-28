import AppKit

@MainActor
enum EditKeys {
    static func perform(_ event: NSEvent, in window: NSWindow) -> Bool {
        guard let action = action(for: event), let text = window.firstResponder as? NSTextView else { return false }
        if action == #selector(NSText.paste(_:)) { CopyOnSelect.willPaste(into: text) }
        return text.tryToPerform(action, with: nil)
    }

    private static func action(for event: NSEvent) -> Selector? {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command), !flags.contains(.option), !flags.contains(.control) else { return nil }
        let key = event.charactersIgnoringModifiers?.lowercased()
        if flags.contains(.shift) {
            return key == "z" ? Selector(("redo:")) : nil
        }
        switch key {
        case "c": return #selector(NSText.copy(_:))
        case "v": return #selector(NSText.paste(_:))
        case "x": return #selector(NSText.cut(_:))
        case "a": return #selector(NSText.selectAll(_:))
        case "z": return Selector(("undo:"))
        default: return nil
        }
    }
}
