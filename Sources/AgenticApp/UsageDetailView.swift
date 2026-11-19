import AgenticCore
import SwiftUI

/// The popover behind a provider's name, or behind the failure line (`provider` nil). The rows
/// already show each window's reset, so the popover keeps only what they do
/// not: the reason for the last failure, the extra windows, the estimate note and "Refresh".
struct UsageDetailView: View {
    let model: UsageModel
    let provider: UsageProvider?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageRowSpacing) {
            if let reason = model.failureReason {
                Text(reason)
                    .font(.callout)
                    .foregroundStyle(.secondary)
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
                        .font(.subheadline.weight(.semibold))
                    UsageWindowDetails(window: extra.window)
                }
            }
            if !usage.isExact {
                Text(Strings.estimateNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
