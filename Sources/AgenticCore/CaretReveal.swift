import Foundation

public enum CaretReveal {
    public static func offset(selection: NSRange, previous: NSRange) -> Int? {
        let start = selection.location
        let end = NSMaxRange(selection)
        if selection.length == 0 { return start }
        if start == previous.location || start == NSMaxRange(previous) { return end }
        if end == NSMaxRange(previous) || end == previous.location { return start }
        return nil
    }
}
