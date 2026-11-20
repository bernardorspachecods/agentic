import SwiftUI

/// A repo's row in either sidebar, the same in Notes and Board: a chevron that opens or closes the repo,
/// a folder symbol, the repo's name, a dot while `needsAttention`, then the trailing count. The rows
/// under it follow the row in the same flat list (see `SidebarRows`). Without child rows the same chevron
/// button is built but hidden: it draws nothing, is disabled and hidden from accessibility, and keeps its
/// layout so the names line up.
struct RepoSidebarRow: View {
    let title: String
    let count: Int
    var needsAttention = false
    let isExpanded: Bool
    /// False when the repo has no child row to show: no chevron, only its reserved space.
    let hasChildren: Bool
    /// Opens or closes the repo. Nil while it cannot change: the chevron is then disabled.
    var toggle: (() -> Void)?

    /// The same button in both cases, so the reserved width is identical by construction.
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
            if needsAttention {
                AttentionDot()
            }
            Text("\(count)")
                .textRole(.captionSecondary)
        }
    }
}

/// The small dot that marks a repo or column with Needs you cards.
struct AttentionDot: View {
    var body: some View {
        Circle()
            .attentionColor(true)
            .frame(width: DesignSystem.attentionDotSize, height: DesignSystem.attentionDotSize)
            .accessibilityLabel(Strings.columnTitle(.needsYou))
    }
}
