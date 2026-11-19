import AgenticCore
import SwiftUI

/// The detail column in repos mode: the selected repo's page with the "Open Claude" button.
struct RepoDetailView: View {
    @Bindable var model: ReposModel

    var body: some View {
        if let repo = model.selectedRepo {
            page(for: repo)
                .navigationTitle(repo.name)
        } else {
            ContentUnavailableView(Strings.chooseRepo, systemImage: "folder")
        }
    }

    private func page(for repo: Repo) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.repoPageSpacing) {
            Text(repo.path)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .foregroundStyle(repo.isAvailable ? .primary : .secondary)
            if !repo.isAvailable {
                Label(Strings.folderNotFound, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                Button(Strings.openClaude) {
                    model.openClaude(repo)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!model.canOpen(repo))
                if model.isLaunching {
                    ProgressView()
                        .controlSize(.small)
                    Text(Strings.launching)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: DesignSystem.repoPageMaxWidth, alignment: .leading)
        .padding(DesignSystem.repoPageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
