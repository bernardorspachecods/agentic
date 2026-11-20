import SwiftUI

/// The trash zone under the board's columns, shown while a card is dragged. A card released over it asks to
/// delete it through the model, which runs the same confirm alert as the menu. It lights up only while a card
/// that offers Delete is over it.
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
