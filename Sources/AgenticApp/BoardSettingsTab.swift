import AgenticCore
import Foundation
import SwiftUI

/// The Board tab of the Settings window: one button that puts the side columns back to their default width.
/// The board reads the stored widths through `@AppStorage`, so an open board shows the defaults at once.
struct BoardSettingsTab: View {
    var body: some View {
        Form {
            Section {
                Button(Strings.resetColumnWidths) {
                    UserDefaults.standard.removeObject(forKey: SettingsKeys.boardToDoWidth)
                    UserDefaults.standard.removeObject(forKey: SettingsKeys.boardToMergeWidth)
                }
            } footer: {
                Text(Strings.resetColumnWidthsCaption)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.board.title)
    }
}
