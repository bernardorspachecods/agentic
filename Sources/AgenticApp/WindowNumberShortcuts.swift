import Carbon.HIToolbox

extension GlobalHotKey.Binding {
    static let windowNumbers: [(number: Int, binding: GlobalHotKey.Binding)] = [
        (1, digit(kVK_ANSI_1)), (2, digit(kVK_ANSI_2)), (3, digit(kVK_ANSI_3)),
        (4, digit(kVK_ANSI_4)), (5, digit(kVK_ANSI_5)), (6, digit(kVK_ANSI_6)),
        (7, digit(kVK_ANSI_7)), (8, digit(kVK_ANSI_8)), (9, digit(kVK_ANSI_9)),
    ]

    private static func digit(_ keyCode: Int) -> GlobalHotKey.Binding {
        GlobalHotKey.Binding(keyCode: UInt32(keyCode), modifiers: UInt32(controlKey))
    }
}
