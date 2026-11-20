import SwiftUI

/// A repo's row in either sidebar, the same in Notes and Board: a folder symbol, the repo's name, a dot
/// while `needsAttention`, then the trailing count. The sidebar's disclosure is the row's container.
struct RepoSidebarRow: View {
    let title: String
    let count: Int
    var needsAttention = false

    var body: some View {
        HStack {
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
