import Carbon.HIToolbox

extension GlobalHotKey.Binding {
    static let voiceNote = GlobalHotKey.Binding(
        keyCode: UInt32(kVK_ANSI_N),
        modifiers: UInt32(controlKey | optionKey | cmdKey)
    )
}
