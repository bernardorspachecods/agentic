import AgenticCore
import Foundation

/// The card detail view: a double-click on a card opens it with the card's full text, and Close or Escape
/// dismisses it. The view renders what this extension gives it.
extension BoardModel {
    /// Opens the detail view for `item`, unless another sheet or alert is open.
    func openDetail(_ item: BoardItem) {
        guard !isModalOpen else { return }
        detailItem = item
    }

    /// Closes the detail view. A message it was showing goes with it, so it does not come back as the window's alert.
    func closeDetail() {
        if detailItem != nil { clearMessage() }
        detailItem = nil
    }

    /// The name of the item's repo, as the cards show it.
    func detailRepoName(for item: BoardItem) -> String {
        BoardRepoPath.label(for: item.repoPath, in: repos)
    }

    /// The complete body, trimmed; nil when it is empty.
    func detailBody(for item: BoardItem) -> String? {
        let trimmed = item.body.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// A stored task can be edited only while it remains a plain, sessionless, worktree-free To-do.
    func canEditDetail(_ item: BoardItem) -> Bool {
        guard case .task(let task) = item else { return false }
        guard let current = listedTask(id: task.id) else { return false }
        return current.kind == .task && BoardColumns.column(for: current) == .todo
            && current.session == nil && current.worktree == nil
    }

    /// Saves an edited backlog entry or eligible stored task, then refreshes the board.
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
