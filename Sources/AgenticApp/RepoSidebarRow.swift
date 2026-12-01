import SwiftUI

struct RepoSidebarRow: View {
    let title: String
    let count: Int
    let isExpanded: Bool
    let hasChildren: Bool
    var toggle: (() -> Void)?

    private var chevron: some View {
        Button {
            toggle?()
        } label: {
            Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                .frame(width: DesignSystem.repoChevronWidth)
        }
        .buttonStyle(.borderless)
        .disabled(toggle == nil)
        .accessibilityLabel(isExpanded ? Strings.collapseRepo : Strings.expandRepo)
    }

    var body: some View {
        HStack(spacing: DesignSystem.repoRowSpacing) {
            if hasChildren {
                chevron
            } else {
                chevron
                    .hidden()
                    .disabled(true)
                    .accessibilityHidden(true)
            }
            Image(systemName: "folder")
                .frame(width: DesignSystem.repoSymbolWidth)
            Text(title)
                .textRole(.body)
                .lineLimit(1)
            Spacer()
            Text("\(count)")
                .textRole(.captionSecondary)
        }
    }
}
