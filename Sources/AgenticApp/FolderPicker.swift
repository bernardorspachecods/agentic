import Foundation

/// The rule of the system folder picker that the Repositories tab and the "Add To-do" form share: cancelling the
/// picker is not an error, so it changes nothing.
enum FolderPicker {
    static func isCancel(_ error: Error) -> Bool {
        (error as? CocoaError)?.code == .userCancelled
    }
}
