import AgenticCore
import Carbon.HIToolbox

extension GlobalHotKey.Binding {
    @MainActor
    init?(_ shortcut: ShortcutBinding) {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        let code = KeyCodeLookup.keyCode(for: shortcut.key) { code, shift in
            Self.character(at: code, shift: shift, layout: data)
        }
        guard let code else { return nil }
        var modifiers = 0
        if shortcut.modifiers.contains(.control) { modifiers |= controlKey }
        if shortcut.modifiers.contains(.option) { modifiers |= optionKey }
        if shortcut.modifiers.contains(.shift) { modifiers |= shiftKey }
        if shortcut.modifiers.contains(.command) { modifiers |= cmdKey }
        self.init(keyCode: UInt32(code), modifiers: UInt32(modifiers))
    }

    private static func character(at code: UInt16, shift: Bool, layout: Data) -> Character? {
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = layout.withUnsafeBytes { bytes in
            UCKeyTranslate(
                bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress,
                code,
                UInt16(kUCKeyActionDisplay),
                shift ? UInt32(shiftKey >> 8) : 0,
                UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask),
                &deadKeys,
                characters.count,
                &length,
                &characters
            )
        }
        guard status == noErr, length > 0 else { return nil }
        return String(utf16CodeUnits: characters, count: length).first
    }
}
