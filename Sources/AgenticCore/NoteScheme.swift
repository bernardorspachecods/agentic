import Foundation

public enum NoteScheme: Sendable {
    case timestamped
    case repoNotes

    func accepts(_ id: String) -> Bool {
        switch self {
        case .timestamped: NoteRules.isValidID(id)
        case .repoNotes: NoteRules.isRepoNoteName(id)
        }
    }

    func title(id: String, text: String) -> String {
        switch self {
        case .timestamped: NoteRules.title(of: text)
        case .repoNotes: id
        }
    }

    var assetsFolderName: String {
        switch self {
        case .timestamped: "assets"
        case .repoNotes: ".notes-assets"
        }
    }

    var createsRoot: Bool {
        self == .timestamped
    }

    func newID(now: Date, isTaken: (String) -> Bool) -> String {
        switch self {
        case .timestamped:
            let stamp = Self.stamp(for: now)
            var id = stamp
            var suffix = 2
            while isTaken(id) {
                id = "\(stamp)-\(suffix)"
                suffix += 1
            }
            return id
        case .repoNotes:
            var id = "notes"
            var number = 2
            while isTaken(id) {
                id = "notes\(number)"
                number += 1
            }
            return id
        }
    }

    private static func stamp(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return formatter.string(from: date)
    }
}
