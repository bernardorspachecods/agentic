import AgenticCore
import SwiftUI

/// The popover behind a provider's name, or behind the failure line (`provider` nil): the
/// reason for the last failure, each window's reset and pace, the extra windows, and "Atualizar".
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
                providerDetails(provider)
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
    private func providerDetails(_ provider: UsageProvider) -> some View {
        if let usage = model.usage(for: provider) {
            Text(Strings.providerName(provider))
                .font(.headline)
            UsageWindowDetail(label: Strings.sessionWindow, window: usage.session, pace: usage.sessionPace)
            UsageWindowDetail(label: Strings.weeklyWindow, window: usage.weekly, pace: usage.weeklyPace)
            ForEach(usage.extraWindows.indices, id: \.self) { index in
                UsageWindowDetail(
                    label: usage.extraWindows[index].title,
                    window: usage.extraWindows[index].window,
                    pace: nil
                )
            }
            if !usage.isExact {
                Text(Strings.estimateNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else if model.snapshot != nil {
            Text(Strings.notConfigured)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

/// One window in the details: the spent and expected shares, the pace as a sentence, and the reset.
private struct UsageWindowDetail: View {
    let label: String
    let window: UsageWindow?
    let pace: UsagePace?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
            if let window {
                Text(label)
                    .font(.subheadline.weight(.semibold))
                Text(Strings.spent(
                    UsageFormat.percent(window.usedPercent),
                    expected: pace?.expectedUsedPercent.map(UsageFormat.percent)
                ))
                if let pace {
                    Text(Strings.paceSentence(pace))
                        .foregroundStyle(pace.willLastToReset ? Color.secondary : DesignSystem.usageWarning)
                }
                Text(Self.resetText(window.resetsAt))
                    .foregroundStyle(.secondary)
            } else {
                Text(label)
                    .font(.subheadline.weight(.semibold))
                Text(Strings.noWindowData)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
    }

    /// The reset in relative words and as an absolute time, in the user's locale.
    private static func resetText(_ date: Date) -> String {
        Strings.resetLine(
            relative: date.formatted(.relative(presentation: .numeric, unitsStyle: .abbreviated)),
            absolute: date.formatted(date: .abbreviated, time: .shortened)
        )
    }
}
