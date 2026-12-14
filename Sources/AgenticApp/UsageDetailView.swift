import AgenticCore
import SwiftUI

struct UsageDetailView: View {
    let model: UsageModel
    let provider: UsageProvider

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageRowSpacing) {
            if let failure = reading.failure {
                Text(UsageMessages.reason(for: failure))
                    .textRole(.explanation)
            }
            extraWindows
            Button(Strings.refreshUsage) {
                model.refresh(.button)
            }
            .disabled(reading.isRunning)
        }
        .padding(DesignSystem.usageRowSpacing)
        .frame(width: DesignSystem.usagePopoverWidth, alignment: .leading)
    }

    private var reading: UsageReading {
        model.reading(for: provider)
    }

    @ViewBuilder
    private var extraWindows: some View {
        if let usage = reading.usage {
            ForEach(usage.extraWindows.indices, id: \.self) { index in
                let extra = usage.extraWindows[index]
                VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
                    HStack {
                        Text(extra.title)
                        Spacer()
                        Text(Strings.percent(UsageFormat.percent(extra.window.usedPercent)))
                            .monospacedDigit()
                    }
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
