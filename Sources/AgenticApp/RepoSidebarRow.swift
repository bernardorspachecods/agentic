import SwiftUI

/// A repo's row in either sidebar, the same in Notes and Board: a chevron that opens or closes the repo,
/// a folder symbol, the repo's name, a dot while `needsAttention`, then the trailing count. The rows
/// under it follow the row in the same flat list (see `SidebarRows`).
struct RepoSidebarRow: View {
    let title: String
    let count: Int
    var needsAttention = false
    let isExpanded: Bool
    /// Opens or closes the repo. Nil while it cannot change: the chevron is then disabled.
    var toggle: (() -> Void)?

    var body: some View {
        HStack {
            Button {
                toggle?()
            } label: {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .frame(width: DesignSystem.repoChevronWidth)
            }
            .buttonStyle(.borderless)
            .disabled(toggle == nil)
            .accessibilityLabel(isExpanded ? Strings.collapseRepo : Strings.expandRepo)
            Image(systemName: "folder")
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

/// The small dot that marks a card in To be merged.
struct AttentionDot: View {
    var body: some View {
        Circle()
            .attentionColor(true)
            .frame(width: DesignSystem.attentionDotSize, height: DesignSystem.attentionDotSize)
            .accessibilityLabel(Strings.columnReview)
    }
}
