/// Where the "Add To-do" form is shown: nowhere, the main window's sheet (the toolbar "+"), or the floating
/// panel that the menu bar's "New Task…" opens. One value says it, so the form is never open in two places.
public enum AddPresentation: Equatable, Sendable {
    case none
    case sheet
    case panel

    /// True while the form is shown in some place. The menu bar's "New Task…" is disabled then, and the board's keys
    /// and drops do nothing.
    public var isOpen: Bool {
        self != .none
    }

    /// Whether the main window shows the board's message as its alert. A message from the panel's form is shown in
    /// the panel instead, so the window's alert never repeats it.
    public func showsMessageInWindow(hasMessage: Bool) -> Bool {
        hasMessage && self != .panel
    }
}
