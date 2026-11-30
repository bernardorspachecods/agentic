import AgenticCore
import SwiftUI

/// The repository row of the "New To-do" form: a menu that shows where the choice creates its to-do. The one decision
/// is `AddRepoSelection.target(for:)`: the listed repo it names is the one checked and shown, and under Task or Claude with a
/// folder outside the list in use the folder is shown and no repo is checked. Each repo is a toggle whose setter always
/// chooses that repo, so choosing the repo already checked still discards the folder. For Task and Claude the menu also
/// offers Other…, which opens the folder picker (`onOther`). The row is the same for every choice, so it does not change shape.
struct BoardAddRepoMenu: View {
    let repos: [Repo]
    let choice: AddTaskChoice
    @Binding var selection: AddRepoSelection
    let onOther: () -> Void

    /// Where the choice creates its to-do; the row, its check and its name all follow it.
    private var target: AddRepoTarget? {
        selection.target(for: choice)
    }

    var body: some View {
        LabeledContent(Strings.repositoryLabel) {
            Menu {
                ForEach(repos) { repo in
                    Toggle(repo.name, isOn: checkBinding(for: repo.id))
                }
                if choice.allowsFolderOutsideList {
                    Divider()
                    Button(Strings.otherFolderItem, action: onOther)
                }
            } label: {
                Text(shownName)
            }
            .help(helpText)
            .accessibilityLabel(Strings.repositoryLabel)
            .accessibilityValue(shownName)
        }
    }

    /// Checked for the listed repo the target names. Choosing any repo chooses it, checked or not.
    private func checkBinding(for repoID: String) -> Binding<Bool> {
        Binding(
            get: { target?.listedRepoID == repoID },
            set: { _ in selection.select(repoID: repoID) }
        )
    }

    /// The folder outside the list by its last path component, else the listed repo's name, else nothing.
    private var shownName: String {
        switch target {
        case .folder: selection.otherFolderName ?? ""
        case .listed(let id): repos.first { $0.id == id }?.name ?? ""
        case nil: ""
        }
    }

    /// The full path of the folder outside the list while it is the target; nothing otherwise.
    private var helpText: String {
        if case .folder(let path) = target { return path }
        return ""
    }
}
