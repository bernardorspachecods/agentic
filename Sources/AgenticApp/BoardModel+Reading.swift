import AgenticCore
import Foundation

/// The reads of one board reload, off the main actor: the `bkf` listing and merge queues, the tmux windows and the
/// backlogs of the available repos. They touch no state of the model; `BoardModel.reload` keeps what they say.
extension BoardModel {
    /// Reads what the tick needs, off the main actor, and touches no state of the model. The listing, and the merge
    /// queue when a to-merge task is listed, are read only when `listNow` says so. The tmux windows are read on
    /// every tick, because a closed window changes no file of the store; the read is skipped when no listed task
    /// records a window. The backlogs of the available repos are read each tick.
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

    /// One `bkf task list`. A success moves the store watch to the listing's generation.
    nonisolated private static func fetchListing(client: BkfClient, watch: BkfStoreWatch) -> ReadOutcome<BkfTaskListing> {
        do {
            let fresh = try client.list()
            watch.observe(fresh)
            return .read(fresh)
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    /// One `bkf merge status`, read only.
    nonisolated private static func fetchMergeStatus(client: BkfClient) -> ReadOutcome<BkfMergeStatus> {
        do {
            return .read(try client.mergeStatus())
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }

    /// The tmux windows the window rule needs now (`BoardLiveTasks.currentWindows`).
    nonisolated private static func readWindows(_ tasks: [BkfTask]) -> ReadOutcome<[LiveTmuxWindow]> {
        do {
            return .read(try BoardLiveTasks.currentWindows(for: tasks, tmux: TmuxLocator.find()))
        } catch {
            return .failed(BoardMessages.message(for: error))
        }
    }
}

/// What one reload read off the main actor, before it is turned into the facts the window shows.
struct BoardReading: Sendable {
    let listing: ReadOutcome<BkfTaskListing>
    let merge: ReadOutcome<BkfMergeStatus>
    let windows: ReadOutcome<[LiveTmuxWindow]>
    /// The backlog entries of each available repo, keyed by `Repo.canonicalPath` of its folder.
    let backlog: [String: [BacklogEntry]]
}

/// The outcome of one read a reload asked for: `skipped` when it was not asked, or `failed` with the message to show.
enum ReadOutcome<Value: Sendable>: Sendable {
    case skipped
    case read(Value)
    case failed(String)
}
