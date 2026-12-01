import AgenticCore
import Foundation

extension BoardModel {
    nonisolated static func read(
        client: BkfClient, watch: BkfStoreWatch,
        listNow: Bool, repos: [Repo], known: [BkfTask]
    ) -> BoardReading {
        let listing: ReadOutcome<BkfTaskListing> = listNow ? fetchListing(client: client, watch: watch) : .skipped
        var tasks = known
        if case .read(let fresh) = listing { tasks = fresh.tasks }
        var merge: ReadOutcome<BkfMergeStatus> = .skipped
        if listNow, tasks.contains(where: { $0.status == .toMerge }) {
            merge = fetchMergeStatus(client: client)
        }
        var backlog: [String: [BacklogEntry]] = [:]
        for repo in repos {
            backlog[Repo.canonicalPath(repo.path)] = BacklogReader.entries(repoRoot: URL(fileURLWithPath: repo.path, isDirectory: true))
        }
        return BoardReading(
            listing: listing, merge: merge, windows: readWindows(tasks), backlog: backlog
        )
    }

    nonisolated private static func fetchListing(client: BkfClient, watch: BkfStoreWatch) -> ReadOutcome<BkfTaskListing> {
        do {
            let fresh = try client.list()
            watch.observe(fresh)
            return .read(fresh)
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    nonisolated private static func fetchMergeStatus(client: BkfClient) -> ReadOutcome<BkfMergeStatus> {
        do {
            return .read(try client.mergeStatus())
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    nonisolated private static func readWindows(_ tasks: [BkfTask]) -> ReadOutcome<[LiveTmuxWindow]> {
        do {
            return .read(try BoardLiveTasks.currentWindows(for: tasks, tmux: TmuxLocator.find()))
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }
}

struct BoardReading: Sendable {
    let listing: ReadOutcome<BkfTaskListing>
    let merge: ReadOutcome<BkfMergeStatus>
    let windows: ReadOutcome<[LiveTmuxWindow]>
    let backlog: [String: [BacklogEntry]]
}

enum ReadOutcome<Value: Sendable>: Sendable {
    case skipped
    case read(Value)
    case failed(String)
}
