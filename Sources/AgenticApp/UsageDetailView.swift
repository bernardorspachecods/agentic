import AgenticCore
import SwiftUI

struct UsageDetailView: View {
    let model: UsageModel
    let provider: UsageProvider?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageRowSpacing) {
            if let reason = model.failureReason {
                Text(reason)
                    .textRole(.explanation)
            }
            if let provider {
                extraWindows(provider)
            }
            Button(Strings.refreshUsage) {
                model.refresh(manual: true)
            }
            .disabled(model.isRefreshing)
        }
        .padding(DesignSystem.usageRowSpacing)
        .frame(width: DesignSystem.usagePopoverWidth, alignment: .leading)
    }

    @ViewBuilder
    private func extraWindows(_ provider: UsageProvider) -> some View {
        if let usage = model.usage(for: provider) {
            ForEach(usage.extraWindows.indices, id: \.self) { index in
                let extra = usage.extraWindows[index]
                VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
                    Text(extra.title)
                        .textRole(.subtitle)
                    UsageWindowDetails(window: extra.window)
                }
            }
            if !usage.isExact {
                Text(Strings.estimateNote)
                    .textRole(.captionSecondary)
            }
        }
    }
}
