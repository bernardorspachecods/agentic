import SwiftUI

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
