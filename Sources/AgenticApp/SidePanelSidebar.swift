import AgenticCore
import SwiftUI

struct SidePanelSidebar: View {
    @Bindable var side: SidePanelModel
    let expansion: RepoExpansion

    var body: some View {
        List(selection: selectionBinding) {
            Section(Strings.dailyTitle) {
                if let dailyURL {
                    DailyRow()
                        .tag(dailyURL)
                }
            }
            if !side.added.isEmpty {
                Section(Strings.sidePanelFiles) {
                    ForEach(side.added, id: \.self) { url in
                        FileRow(name: url.lastPathComponent)
                            .tag(url)
                    }
                }
            }
            Section(Strings.repositoriesTitle) {
                ForEach(rows) { row in
                    switch row {
                    case .repo(let repo):
                        RepoSidebarRow(title: repo.name, count: repo.count, isExpanded: repo.isExpanded,
                                       hasChildren: repo.hasChildren, toggle: expansion.toggleAction(repo),
                                       showsCount: false)
                    case .note(let key, let title):
                        if let file = side.noteFile(key) {
                            NoteRow(title: title)
                                .tag(file)
                                .padding(.leading, DesignSystem.sidebarChildIndent)
                                .contextMenu {
                                    Button(Strings.deleteNote, systemImage: "trash", role: .destructive) {
                                        side.requestDeleteNote(key)
                                    }
                                }
                        }
                    case .todo:
                        EmptyView()
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .contentMargins(.top, DesignSystem.sidePanelSidebarTopInset, for: .scrollContent)
        .frame(width: DesignSystem.sidePanelSidebarWidth)
        .frame(maxHeight: .infinity)
    }

    private var rows: [SidebarRow] {
        SidebarRows.notes(sections: side.sections, collapsed: expansion.collapsed, searching: false)
    }

    private var dailyURL: URL? {
        side.daily.url.map(SidePanelFiles.canonical)
    }

    private var selectionBinding: Binding<URL?> {
        Binding(
            get: { side.selectedURL },
            set: { url in
                if let url { side.select(url) }
            }
        )
    }
}

private struct FileRow: View {
    let name: String

    var body: some View {
        HStack(spacing: DesignSystem.repoRowSpacing) {
            Image(systemName: "doc")
                .frame(width: DesignSystem.repoSymbolWidth)
            Text(name)
                .textRole(.body)
                .lineLimit(1)
        }
    }
}

struct DailyRow: View {
    var body: some View {
        HStack(spacing: DesignSystem.repoRowSpacing) {
            Image(systemName: "chevron.right")
                .frame(width: DesignSystem.repoChevronWidth)
                .hidden()
                .accessibilityHidden(true)
            Image(systemName: "calendar")
                .frame(width: DesignSystem.repoSymbolWidth)
            Text(DailyLocation.fileName)
                .textRole(.body)
                .lineLimit(1)
        }
    }
}

struct NoteRow: View {
    let title: String

    var body: some View {
        Text(title)
            .textRole(.body)
            .lineLimit(1)
    }
}
