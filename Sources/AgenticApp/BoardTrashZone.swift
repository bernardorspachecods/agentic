import SwiftUI

struct BoardTrashZone: View {
    let model: BoardModel

    var body: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            Image(systemName: "trash")
            Text(Strings.trashZone)
                .textRole(.groupTitle)
        }
        .frame(maxWidth: .infinity, minHeight: DesignSystem.trashZoneHeight)
        .boardTrashZone(isTargeted: model.highlightedTarget == .trash)
        .reportsDropFrame(.trash)
    }
}
