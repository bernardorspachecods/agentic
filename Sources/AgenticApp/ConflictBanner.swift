import SwiftUI

/// The strip over an open document that changed outside the app, with the two answers the user can give.
struct ConflictBanner: View {
    let onKeep: () -> Void
    let onUseDisk: () -> Void

    var body: some View {
        HStack {
            Text(Strings.conflictBanner)
            Spacer()
            Button(Strings.keepMyVersion, action: onKeep)
            Button(Strings.useDiskVersion, action: onUseDisk)
        }
        .padding(.horizontal, DesignSystem.Space.md)
        .padding(.vertical, DesignSystem.Space.sm)
        .barBackground()
    }
}
