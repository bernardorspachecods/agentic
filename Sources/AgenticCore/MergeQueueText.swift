import Foundation

/// The text the app types into a task's window when the owner moves its card to "To be merged", after
/// `bkf merge enter`. It names the steps; the procedure itself is the git-merge-queue skill's. One line, so
/// `bkf task send` types it with a single Enter.
public enum MergeQueueText {
    /// Typed after `bkf merge enter`: the owner moved the task into the queue, and the steps to follow.
    public static let entered = "The owner moved this task to \"to be merged\". Follow the git-merge-queue skill: run `bkf merge wait`, merge the target branch into your branch, run the repo checks, then run `bkf merge verify` and `bkf merge land`. If a step fails, run `bkf merge fail --reason ...` with the reason."

    /// Typed after `bkf merge leave`: the owner took the task out of the queue, so the merge flow stops.
    public static let left = "The owner took this task out of \"to be merged\": stop the merge flow, do not run bkf merge land or re-enter the queue, and go on with what you were doing or wait for instructions."
}
