import Foundation
import AgenticCore

/// A failure a fake runner throws to stand for a process that could not start.
struct CheckFailure: Error {
    let message: String
}

/// One named check: `failure` is nil when it passed.
struct Outcome {
    let name: String
    let failure: String?
    /// Set when the check could not run here (for example tmux is missing): printed as SKIP.
    var skipReason: String? = nil
}

func skipped(_ name: String, _ reason: String) -> Outcome {
    Outcome(name: name, failure: nil, skipReason: reason)
}

func expect(_ name: String, _ condition: Bool, _ why: @autoclosure () -> String = "condition was false") -> Outcome {
    Outcome(name: name, failure: condition ? nil : why())
}

func expectEqual<T: Equatable>(_ name: String, _ actual: T, _ expected: T) -> Outcome {
    expect(name, actual == expected, "got \(actual), expected \(expected)")
}

/// Passes only when `body` throws exactly `expected`.
func expectThrows<T>(_ name: String, _ expected: NotesError, _ body: () throws -> T) -> Outcome {
    expectError(name, expected, body)
}

/// Passes only when `body` throws exactly `expected`.
func expectRepoThrows<T>(_ name: String, _ expected: RepoError, _ body: () throws -> T) -> Outcome {
    expectError(name, expected, body)
}

func expectError<E: Error & Equatable, T>(_ name: String, _ expected: E, _ body: () throws -> T) -> Outcome {
    do {
        _ = try body()
        return Outcome(name: name, failure: "returned normally, expected \(expected)")
    } catch let error as E {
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

/// The names in a directory, sorted; used to show that an operation left a folder as it was.
func directoryNames(_ url: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: url.path).sorted()
}
