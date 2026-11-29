import Carbon.HIToolbox

/// The shortcut of voice notes: Control-Option-Command-N. It opens a note, and is not taken while one is open.
extension GlobalHotKey.Binding {
    static let voiceNote = GlobalHotKey.Binding(
        keyCode: UInt32(kVK_ANSI_N),
        modifiers: UInt32(controlKey | optionKey | cmdKey)
    )
}
