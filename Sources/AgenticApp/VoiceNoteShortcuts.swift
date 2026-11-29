import Carbon.HIToolbox

/// The two shortcuts of voice notes. Each is Control-Option-Command with one letter.
extension GlobalHotKey.Binding {
    /// Starts a spoken capture, or stops it and files it.
    static let voiceNote = GlobalHotKey.Binding(
        keyCode: UInt32(kVK_ANSI_N),
        modifiers: UInt32(controlKey | optionKey | cmdKey)
    )
    /// Opens a typed capture.
    static let typeNote = GlobalHotKey.Binding(
        keyCode: UInt32(kVK_ANSI_T),
        modifiers: UInt32(controlKey | optionKey | cmdKey)
    )
}
