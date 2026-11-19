import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

/// The Repositories tab of the Settings window: the list of repos that the menu bar panel opens
/// Claude in. "+" adds a folder with the system folder picker; "-" and the context menu remove the
/// selected repo from the list only, never touching its folder. Errors show as an alert in this window.
struct RepositoriesSettingsTab: View {
    @Environment(ReposModel.self) private var model
    @State private var selection: String?
    @State private var isImporting = false

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            List(selection: $selection) {
                ForEach(model.repos) { repo in
                    RepoRow(repo: repo)
                        .tag(repo.id)
                        .contextMenu {
                            Button(Strings.removeRepo, systemImage: "minus.circle") {
                                remove(repo.id)
                            }
                        }
                }
            }
            .listStyle(.bordered)
            .overlay { emptyState }
            .frame(height: DesignSystem.settingsRepoListHeight)
            HStack(spacing: DesignSystem.Space.sm) {
                Button(Strings.addRepo, systemImage: "plus") {
                    isImporting = true
                }
                .help(Strings.addRepo)
                Button(Strings.removeRepo, systemImage: "minus") {
                    if let selection { remove(selection) }
                }
                .help(Strings.removeRepo)
                .disabled(selection == nil)
            }
            .labelStyle(.iconOnly)
            Text(Strings.repositoriesCaption)
                .textRole(.captionSecondary)
        }
        .padding(DesignSystem.Space.lg)
        .navigationTitle(SettingsTab.repositories.title)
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
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { model.listActionError = nil }
        } message: {
            Text(model.listActionError ?? "")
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

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { model.listActionError != nil },
            set: { if !$0 { model.listActionError = nil } }
        )
    }

    private func remove(_ id: String) {
        model.remove(id)
        if selection == id { selection = nil }
    }
}

/// One row: the repo's name, and its path as a caption. A repo whose folder is gone is dimmed.
private struct RepoRow: View {
    let repo: Repo

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.hairline) {
            Text(repo.name)
                .lineLimit(1)
                .textRole(repo.isAvailable ? .body : .bodySecondary)
            Text(repo.path)
                .textRole(.captionSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
            if !repo.isAvailable {
                Text(Strings.folderNotFound)
                    .textRole(.captionSecondary)
            }
        }
    }
}
