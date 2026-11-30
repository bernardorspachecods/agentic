import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

/// The Repositories tab of the Settings window: the list of repos that the menu bar panel acts on, and the
/// action it runs for each, as a grouped form. "Add Repository…" adds a folder with the system folder picker; each
/// row's minus button and the context menu remove that repo from the list only, never touching its
/// folder. Errors show as an alert in this window.
struct RepositoriesSettingsTab: View {
    @Environment(ReposModel.self) private var model
    @AppStorage(SettingsKeys.menuBarAction) private var storedAction = MenuBarAction.default.storageValue
    @State private var isImporting = false

    /// The picker's choice, read from the stored value. An unknown stored value reads as the default, so the picker
    /// never shows an empty selection.
    private var menuBarChoice: Binding<MenuBarAction> {
        Binding(get: { MenuBarAction(stored: storedAction) }, set: { storedAction = $0.storageValue })
    }

    var body: some View {
        Form {
            Section {
                Picker(Strings.menuBarActionLabel, selection: menuBarChoice) {
                    ForEach(MenuBarAction.allCases, id: \.self) { action in
                        Text(Strings.menuBarActionTitle(action)).tag(action)
                    }
                }
            } footer: {
                Text(Strings.menuBarActionCaption)
            }
            Section {
                Button(Strings.addRepo, systemImage: "plus") {
                    isImporting = true
                }
            } footer: {
                Text(Strings.repositoriesCaption)
            }
            Section {
                ForEach(model.repos) { repo in
                    RepoRow(repo: repo) { remove(repo.id) }
                        .contextMenu {
                            Button(Strings.removeRepo, systemImage: "minus.circle") {
                                remove(repo.id)
                            }
                        }
                }
                emptyState
            }
        }
        .formStyle(.grouped)
        .frame(height: DesignSystem.settingsRepoListHeight)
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
    }
}

/// One row: the repo's name, and its path as a caption, with a button that removes it from the list.
/// A repo whose folder is gone is dimmed.
private struct RepoRow: View {
    let repo: Repo
    let onRemove: () -> Void

    var body: some View {
        HStack {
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
            Spacer()
            Button(Strings.removeRepo, systemImage: "minus.circle", action: onRemove)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help(Strings.removeRepo)
        }
    }
}
