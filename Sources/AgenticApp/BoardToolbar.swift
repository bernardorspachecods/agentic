import SwiftUI

/// The Board section's toolbar items, on the trailing side of the window while Board is selected: the
/// repository picker ("All Repositories" or one repo) and the "+" that adds a to-do.
struct BoardToolbar: ToolbarContent {
    @Bindable var model: BoardModel

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Picker(Strings.repositoryLabel, selection: repoBinding) {
                Text(Strings.allRepositories).tag(String?.none)
                ForEach(model.availableRepos) { repo in
                    Text(repo.name).tag(Optional(repo.id))
                }
            }
            .labelsHidden()
            .fixedSize()
            Button(Strings.addTask, systemImage: "plus") {
                model.beginAddTask()
            }
            .labelStyle(.iconOnly)
            .help(Strings.addTask)
        }
    }

    private var repoBinding: Binding<String?> {
        Binding(get: { model.selectedRepoID }, set: { model.select(repo: $0) })
    }
}
