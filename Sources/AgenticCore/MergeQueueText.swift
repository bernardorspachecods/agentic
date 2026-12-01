import Foundation

public enum MergeQueueText {
    public static let asked = "The owner asks you to merge your work. Follow the git-merge-queue skill: commit, run `bkf merge enter` from your worktree, then `bkf merge wait`, merge the target branch into your branch, run the repo checks, then run `bkf merge verify` and `bkf merge land`. If a step fails, run `bkf merge fail --reason ...` with the reason."

    public static let left = "The owner took this task out of \"to be merged\": stop the merge flow, do not run bkf merge land or re-enter the queue, and go on with what you were doing or wait for instructions."
}
