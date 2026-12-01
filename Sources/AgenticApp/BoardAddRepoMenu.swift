import AgenticCore
import SwiftUI

struct BoardAddRepoMenu: View {
    let repos: [Repo]
    let choice: AddTaskChoice
    @Binding var selection: AddRepoSelection
    let onOther: () -> Void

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

    private func checkBinding(for repoID: String) -> Binding<Bool> {
        Binding(
            get: { target?.listedRepoID == repoID },
            set: { _ in selection.select(repoID: repoID) }
        )
    }

    private var shownName: String {
        switch target {
        case .folder: selection.otherFolderName ?? ""
        case .listed(let id): repos.first { $0.id == id }?.name ?? ""
        case nil: ""
        }
    }

    private var helpText: String {
        if case .folder(let path) = target { return path }
        return ""
    }
}
