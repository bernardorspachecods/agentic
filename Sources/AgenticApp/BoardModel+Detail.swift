import AgenticCore
import Foundation

extension BoardModel {
    func openDetail(_ item: BoardItem) {
        guard !isModalOpen else { return }
        detailItem = item
    }

    func closeDetail() {
        if detailItem != nil { clearMessage() }
        detailItem = nil
    }

    func detailRepoName(for item: BoardItem) -> String {
        BoardRepoPath.label(for: item.repoPath, in: repos)
    }

    func detailBody(for item: BoardItem) -> String? {
        let trimmed = item.body.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func canEditDetail(_ item: BoardItem) -> Bool {
        guard case .task(let task) = item else { return false }
        guard let current = listedTask(id: task.id) else { return false }
        return current.kind == .task && BoardColumns.column(for: current) == .todo
            && current.session == nil && current.worktree == nil
    }

    func saveDetailEdit(item: BoardItem, title: String, body: String) async -> Bool {
        switch item {
        case .backlog(let path, let entry):
            if title.trimmingCharacters(in: .whitespacesAndNewlines) != entry.heading, hasTask(source: entry.key) {
                report(Strings.backlogRenameLinked)
                return false
            }
            do {
                let updated = try await Task.detached {
                    try BacklogWriter.update(
                        repoRoot: URL(fileURLWithPath: path, isDirectory: true), entry: entry, title: title, body: body
                    )
                }.value
                detailItem = .backlog(repoPath: path, entry: updated)
                await refreshAfterGesture()
                return true
            } catch BacklogWriteError.entryChanged {
                report(Strings.backlogEntryChanged)
            } catch BacklogWriteError.unsafeFile {
                report(Strings.backlogEntryUnsafe)
            } catch BacklogWriteError.invalidTitle {
                report(Strings.backlogEntryInvalidTitle)
            } catch {
                report(Strings.backlogEditFailed)
            }
        case .task(let task):
            guard canEditDetail(item) else { return false }
            let client = self.client
            do {
                let updated = try await Task.detached { try client.edit(id: task.id, title: title, body: body) }.value
                detailItem = .task(updated)
                await refreshAfterGesture()
                return true
            } catch {
                report(BoardMessages.message(for: error))
            }
        }
        return false
    }
}
