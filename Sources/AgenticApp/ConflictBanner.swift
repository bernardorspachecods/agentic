import SwiftUI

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
