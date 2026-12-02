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
        if case .backlog = item { return true }
        return false
    }

    func saveDetailEdit(item: BoardItem, title: String, body: String) async -> Bool {
        switch item {
        case .backlog(let path, let entry):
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
        case .task:
            return false
        }
        return false
    }
}
