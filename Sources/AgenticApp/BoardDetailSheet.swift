import AgenticCore
import SwiftUI

/// The card detail sheet: the full title, the repo's name with its folder, the facts of the item from Core,
/// and the complete body, which scrolls and can be selected. Close and Escape dismiss it.
struct BoardDetailSheet: View {
    let model: BoardModel
    let item: BoardItem

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text(item.title)
                .textRole(.sheetTitle)
                .textSelection(.enabled)
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(model.detailRepoName(for: item))
                    .textRole(.body)
                Text(item.repoPath)
                    .textRole(.captionSecondary)
                    .textSelection(.enabled)
            }
            ForEach(BoardDetail.facts(for: item), id: \.label) { fact in
                HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Space.sm) {
                    Text(fact.label)
                        .textRole(.captionSecondary)
                    Text(fact.value)
                        .textRole(.caption)
                        .textSelection(.enabled)
                }
            }
            ScrollView {
                Text(model.detailBody(for: item) ?? Strings.noDescription)
                    .textRole(.body)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: DesignSystem.detailBodyHeight)
            HStack {
                Spacer()
                Button(Strings.closeButton) {
                    model.closeDetail()
                }
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(DesignSystem.Space.lg)
        .frame(width: DesignSystem.detailSheetWidth)
        .focusEffectDisabled()
    }
}
