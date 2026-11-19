import Foundation

/// The tasks of one folder: one `<id>.md` file per task, written atomically. The folder is the only
/// state; nothing is cached. The app and the CLI share it. Only a file named `<valid id>.md` is a task.
public struct TaskStore: Sendable {
    /// `Agentic/tasks` under the user's Application Support directory.
    public static var defaultDirectory: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        return support.appendingPathComponent("Agentic/tasks", isDirectory: true)
    }

    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /// The file of the task `id`. Throws `invalidID` before any path is built from an id that is not valid.
    public func fileURL(for id: String) throws -> URL {
        guard TaskID.isValid(id) else { throw TaskError.invalidID(id) }
        return directory.appendingPathComponent(id + ".md")
    }

    /// The tasks, sorted by `created` then `id`. A missing folder is an empty list. A task file that
    /// cannot be read is listed by name in `unreadable`; other files in the folder are ignored.
    public func list() throws -> TaskList {
        guard FileManager.default.fileExists(atPath: directory.path) else {
            return TaskList(tasks: [], unreadable: [])
        }
        var tasks = [TaskCard]()
        var unreadable = [String]()
        for name in try FileManager.default.contentsOfDirectory(atPath: directory.path) {
            guard name.hasSuffix(".md"), TaskID.isValid(String(name.dropLast(3))) else { continue }
            do {
                tasks.append(try read(id: String(name.dropLast(3))))
            } catch {
                unreadable.append(name)
            }
        }
        tasks.sort { first, second in
            first.created != second.created ? first.created < second.created : first.id < second.id
        }
        return TaskList(tasks: tasks, unreadable: unreadable)
    }

    /// The task `id`. Throws `unknownTask` when there is no file, `corruptFile` when it cannot be read.
    public func read(id: String) throws -> TaskCard {
        let url = try fileURL(for: id)
        guard FileManager.default.fileExists(atPath: url.path) else { throw TaskError.unknownTask(id) }
        let name = url.lastPathComponent
        guard let data = try? Data(contentsOf: url), let text = String(data: data, encoding: .utf8) else {
            throw TaskError.corruptFile(name)
        }
        return try TaskFile.parse(text, fileName: name)
    }

    /// A new task in status `todo`, with a new id; `created` and `updated` are `now`, in whole seconds.
    @discardableResult
    public func create(
        repoID: String, title: String, body: String = "", source: String? = nil, now: Date
    ) throws -> TaskCard {
        let stamp = TaskFile.wholeSeconds(now)
        let card = TaskCard(
            id: try freshID(at: stamp), repoID: repoID, title: try TaskTitle.clean(title), status: .todo,
            source: source, body: body, created: stamp, updated: stamp
        )
        try write(card)
        return card
    }

    /// Reads the task, applies `change`, sets `updated` to `now` and writes the file. Throws, and writes
    /// nothing, when the task is unknown, corrupt, or `change` throws. `id` and `created` cannot be changed.
    @discardableResult
    public func update(id: String, now: Date, _ change: (inout TaskCard) throws -> Void) throws -> TaskCard {
        var card = try read(id: id)
        try change(&card)
        card.updated = TaskFile.wholeSeconds(now)
        try write(card)
        return card
    }

    /// Removes the task's file. Throws `unknownTask` when there is none.
    public func delete(id: String) throws {
        let url = try fileURL(for: id)
        guard FileManager.default.fileExists(atPath: url.path) else { throw TaskError.unknownTask(id) }
        try FileManager.default.removeItem(at: url)
    }

    // MARK: - Private

    /// Creates the folder on the first write and replaces the file atomically.
    private func write(_ card: TaskCard) throws {
        let text = try TaskFile.serialize(card)
        let url = try fileURL(for: card.id)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url, options: .atomic)
    }

    /// An id whose file does not exist yet. Drawing again is rare: the suffix has 65536 values.
    private func freshID(at now: Date) throws -> String {
        for _ in 0..<1000 {
            let id = TaskID.make(at: now)
            if !FileManager.default.fileExists(atPath: try fileURL(for: id).path) {
                return id
            }
        }
        throw TaskError.idUnavailable
    }
}
