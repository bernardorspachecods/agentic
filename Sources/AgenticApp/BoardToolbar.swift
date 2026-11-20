import SwiftUI

/// The Board section's toolbar item, on the trailing side of the window while Board is selected: the
/// "+" that adds a to-do. The repository choice is the board's sidebar.
struct BoardToolbar: ToolbarContent {
    @Bindable var model: BoardModel

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button(Strings.addTask, systemImage: "plus") {
                model.beginAddTask()
            }
            .labelStyle(.iconOnly)
            .help(Strings.addTask)
        }
    }
}
