import Foundation

/// Task ids: `t` + local `yyyyMMdd-HHmmss` + `-` + 4 lowercase hex characters. Every id that comes
/// from outside is checked by `isValid` before any path is built from it, so an id cannot leave the folder.
public enum TaskID {
    public static let maxLength = 64

    /// True when `id` is 1 to 64 bytes, each `a-z`, `0-9` or `-`. Bytes, not characters, so that a
    /// letter with a combining mark can never pass.
    public static func isValid(_ id: String) -> Bool {
        (1...maxLength).contains(id.utf8.count) && id.utf8.allSatisfy { byte in
            (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
                || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
                || byte == UInt8(ascii: "-")
        }
    }

    /// A new id for `now`, with the local time and 4 random hex characters. Uniqueness in a folder is
    /// the store's job: it draws again when the file already exists.
    static func make(at now: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let suffix = String(format: "%04x", Int.random(in: 0...0xFFFF))
        return "t" + formatter.string(from: now) + "-" + suffix
    }
}
