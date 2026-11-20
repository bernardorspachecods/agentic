import AgenticCore
import SwiftUI

/// The board's sidebar: "All Repositories" and one row per repo whose folder exists, each with its
/// open card count, and the search field that filters the cards. Selecting a row is the board's
/// repository filter. It renders the model and sends intents; it computes nothing.
struct BoardSidebar: View {
    @Bindable var model: BoardModel

    var body: some View {
        List(selection: selectionBinding) {
            BoardSidebarRow(title: Strings.allRepositories, count: model.allRepoCount)
                .tag(BoardRepoRow.all)
            ForEach(model.availableRepos) { repo in
                BoardSidebarRow(title: repo.name, count: model.repoCounts[repo.id] ?? .empty)
                    .tag(BoardRepoRow.repo(repo.id))
            }
        }
        .searchable(text: $model.query, prompt: Strings.searchPrompt)
    }

    private var selectionBinding: Binding<BoardRepoRow> {
        Binding(
            get: { model.selectedRepoID.map(BoardRepoRow.repo) ?? .all },
            set: { row in
                switch row {
                case .all: model.select(repo: nil)
                case .repo(let id): model.select(repo: id)
                }
            }
        )
    }
}

/// What a sidebar row selects: every repo, or one repo by its id.
private enum BoardRepoRow: Hashable {
    case all
    case repo(String)
}

/// One row: the repo's name, then a dot while a card is in To be merged, then the open count.
private struct BoardSidebarRow: View {
    let title: String
    let count: RepoCount

    var body: some View {
        HStack {
            Text(title)
                .lineLimit(1)
            Spacer()
            if count.needsReview {
                Image(systemName: "circle.fill")
                    .attentionColor(true)
                    .accessibilityLabel(Strings.columnReview)
            }
            Text("\(count.open)")
                .textRole(.captionSecondary)
        }
    }
}
