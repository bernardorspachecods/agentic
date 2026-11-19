import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

/// The list of repos from the repo store. "+" adds a folder; the context menu removes a repo from
/// the list only.
struct ReposSidebar: View {
    @Bindable var model: ReposModel
    @State private var isImporting = false

    var body: some View {
        List(selection: $model.selection) {
            ForEach(model.repos) { repo in
                RepoRow(repo: repo)
                    .tag(repo.id)
                    .contextMenu {
                        Button(Strings.removeRepo, systemImage: "minus.circle") {
                            model.remove(repo.id)
                        }
                    }
            }
        }
        .overlay { emptyState }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { model.add(folder: url) }
            case .failure(let error):
                model.importFailed(error)
            }
        }
        .navigationSplitViewColumnWidth(
            min: DesignSystem.sidebarMinWidth,
            ideal: DesignSystem.sidebarIdealWidth,
            max: DesignSystem.sidebarMaxWidth
        )
        .toolbar {
            ToolbarItem {
                Button(Strings.addRepo, systemImage: "plus") {
                    isImporting = true
                }
                .help(Strings.addRepo)
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if let listError = model.listError {
            ContentUnavailableView(Strings.noRepos, systemImage: "exclamationmark.triangle", description: Text(listError))
        } else if model.repos.isEmpty {
            ContentUnavailableView(Strings.noRepos, systemImage: "folder", description: Text(Strings.noReposHint))
        }
    }
}

/// One row: the repo's name, and its path as a caption. A repo whose folder is gone is dimmed.
private struct RepoRow: View {
    let repo: Repo

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(repo.name)
                .lineLimit(1)
                .foregroundStyle(repo.isAvailable ? .primary : .secondary)
            Text(repo.path)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            if !repo.isAvailable {
                Text(Strings.folderNotFound)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
