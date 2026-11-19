import Foundation
import AgenticCore

/// One named check: `failure` is nil when it passed.
struct Outcome {
    let name: String
    let failure: String?
}

func expect(_ name: String, _ condition: Bool, _ why: @autoclosure () -> String = "condition was false") -> Outcome {
    Outcome(name: name, failure: condition ? nil : why())
}

func expectEqual<T: Equatable>(_ name: String, _ actual: T, _ expected: T) -> Outcome {
    expect(name, actual == expected, "got \(actual), expected \(expected)")
}

/// Passes only when `body` throws exactly `expected`.
func expectThrows<T>(_ name: String, _ expected: NotesError, _ body: () throws -> T) -> Outcome {
    do {
        _ = try body()
        return Outcome(name: name, failure: "returned normally, expected \(expected)")
    } catch let error as NotesError {
        return expect(name, error == expected, "threw \(error), expected \(expected)")
    } catch {
        return Outcome(name: name, failure: "threw \(error), expected \(expected)")
    }
}

/// Runs `body` in a fresh folder under the system temp directory, removed afterwards.
/// Notes are never read from or written to the real notes folder.
func withSandbox(_ body: (URL) throws -> [Outcome]) throws -> [Outcome] {
    let base = FileManager.default.temporaryDirectory
        .appendingPathComponent("agentic-core-checks-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    return try body(base)
}

func fixedClock(_ date: Date) -> @Sendable () -> Date {
    { date }
}

/// A date in the local time zone, so names built from it are the same on any machine.
func localDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
    Calendar.current.date(from: DateComponents(
        year: year, month: month, day: day, hour: hour, minute: minute
    )) ?? Date(timeIntervalSince1970: 0)
}

func write(_ url: URL, _ text: String) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(text.utf8).write(to: url)
}

func setModified(_ url: URL, _ date: Date) throws {
    try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
}

func exists(_ url: URL) -> Bool {
    FileManager.default.fileExists(atPath: url.path)
}

/// The file's text as UTF-8, or nil when it cannot be read.
func contents(_ url: URL) -> String? {
    try? String(contentsOf: url, encoding: .utf8)
}
