import Foundation
import AgenticCore

/// `AddPresentation`: which places count as open, and when the window shows a message.
func addPresentationChecks() -> [Outcome] {
    [
        expectEqual("add presentation: none is not open", AddPresentation.none.isOpen, false),
        expectEqual("add presentation: the sheet is open", AddPresentation.sheet.isOpen, true),
        expectEqual("add presentation: the panel is open", AddPresentation.panel.isOpen, true),
        expectEqual("add presentation: the window shows a message while the sheet is open",
                    AddPresentation.sheet.showsMessageInWindow(hasMessage: true), true),
        expectEqual("add presentation: the window shows nothing without a message",
                    AddPresentation.none.showsMessageInWindow(hasMessage: false), false),
        expectEqual("add presentation: the window does not repeat a message from the panel",
                    AddPresentation.panel.showsMessageInWindow(hasMessage: true), false),
    ]
}
