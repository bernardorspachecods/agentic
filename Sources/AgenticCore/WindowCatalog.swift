import Foundation

public enum WindowKind: Equatable, Sendable {
    case tmux(path: String)
    case other
}

public struct WindowLookup: Equatable, Sendable {
    public let windowID: Int
    public let kind: WindowKind

    public init(windowID: Int, kind: WindowKind) {
        self.windowID = windowID
        self.kind = kind
    }
}

public struct WindowCatalog: Equatable, Sendable {
    public static let recheckWindow: TimeInterval = 10

    public struct Reading: Equatable, Sendable {
        public let tmuxWindows: [WindowFrame]
        public let needsLookup: [Int]

        public init(tmuxWindows: [WindowFrame], needsLookup: [Int]) {
            self.tmuxWindows = tmuxWindows
            self.needsLookup = needsLookup
        }
    }

    private struct Entry: Equatable, Sendable {
        let firstSeen: Date
        var kind: WindowKind?
    }

    private var entries: [Int: Entry] = [:]

    public init() {}

    public mutating func read(_ windows: [Int: WindowBounds], at now: Date) -> Reading {
        entries = entries.filter { windows[$0.key] != nil }
        var tmuxWindows: [WindowFrame] = []
        var needsLookup: [Int] = []
        for id in windows.keys.sorted() {
            guard let bounds = windows[id] else { continue }
            let entry = entries[id] ?? Entry(firstSeen: now, kind: nil)
            entries[id] = entry
            switch entry.kind {
            case .tmux(let path)?:
                tmuxWindows.append(WindowFrame(windowID: id, bounds: bounds, path: path))
            case .other?:
                if now.timeIntervalSince(entry.firstSeen) < Self.recheckWindow {
                    needsLookup.append(id)
                }
            case nil:
                needsLookup.append(id)
            }
        }
        return Reading(tmuxWindows: tmuxWindows, needsLookup: needsLookup)
    }

    public mutating func merge(_ lookups: [WindowLookup], at now: Date) {
        for lookup in lookups {
            let firstSeen = entries[lookup.windowID]?.firstSeen ?? now
            entries[lookup.windowID] = Entry(firstSeen: firstSeen, kind: lookup.kind)
        }
    }
}
