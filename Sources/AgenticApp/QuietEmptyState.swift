import SwiftUI

/// The quiet empty state, as Apple's apps show one: a centered line of secondary text, with an optional
/// smaller line under it and no large symbol. The editor, both sidebars and the board use it.
struct QuietEmptyState: View {
    let title: String
    var detail: String?

    var body: some View {
        VStack(spacing: DesignSystem.Space.xs) {
            Text(title)
                .textRole(.bodySecondary)
            if let detail {
                Text(detail)
                    .textRole(.captionSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .padding(DesignSystem.Space.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
