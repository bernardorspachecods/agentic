import AgenticCore
import AppKit
import SwiftUI

struct UsageSection: View {
    let model: UsageModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageRowSpacing) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var content: some View {
        if model.isCodexBarMissing {
            Text(Strings.codexBarMissing)
                .textRole(.caption)
            Button(Strings.openCodexBarSite) {
                NSWorkspace.shared.open(UsageModel.siteURL)
            }
            .controlSize(.small)
        } else {
            ForEach(UsageReading.rows(model.visibility.providers, reading: model.reading), id: \.self) { provider in
                UsageProviderRow(model: model, provider: provider)
            }
        }
    }
}

private struct UsageProviderRow: View {
    let model: UsageModel
    let provider: UsageProvider
    @State private var showsDetails = false

    var body: some View {
        TimelineView(.everyMinute) { _ in
            VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
                Button {
                    showsDetails.toggle()
                } label: {
                    HStack {
                        Text(Strings.providerName(provider))
                            .textRole(.groupTitle)
                        Spacer()
                        if let age = reading.ageToShow(now: Date()) {
                            Text(Strings.usageAge(UsageFormat.duration(seconds: age)))
                                .textRole(.captionSecondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showsDetails) {
                    UsageDetailView(model: model, provider: provider)
                }
                content
            }
        }
    }

    private var reading: UsageReading {
        model.reading(for: provider)
    }

    @ViewBuilder
    private var content: some View {
        if let usage = reading.usage {
            UsageGauge(label: Strings.sessionWindow, window: usage.session)
            UsageGauge(label: Strings.weeklyWindow, window: usage.weekly)
        } else if let failure = reading.failure {
            Text(UsageMessages.reason(for: failure))
                .textRole(.captionSecondary)
        } else {
            HStack(spacing: DesignSystem.usageLineSpacing) {
                ProgressView()
                    .controlSize(.small)
                Text(Strings.usageLoading)
                    .textRole(.captionSecondary)
            }
        }
    }
}

private struct UsageGauge: View {
    let label: String
    let window: UsageWindow?
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
            if let window {
                Button {
                    isExpanded.toggle()
                } label: {
                    ProgressView(value: UsageFormat.barValue(window.usedPercent), total: 100) {
                        HStack {
                            Image(systemName: "chevron.right")
                                .frame(width: DesignSystem.usageChevronWidth)
                                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                                .textRole(.captionSecondary)
                            Text(label)
                            Spacer()
                            Text(Strings.percent(UsageFormat.percent(window.usedPercent)))
                                .monospacedDigit()
                                .attentionColor(isLate)
                        }
                        .textRole(.caption)
                    }
                    .usageGaugeTint(isLate: isLate)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if isExpanded {
                    UsageWindowDetails(window: window)
                }
            } else {
                Text(label)
                    .textRole(.caption)
                Text(Strings.noWindowData)
                    .textRole(.captionSecondary)
            }
        }
    }

    private var isLate: Bool {
        window?.runsOutBeforeReset(now: Date()) ?? false
    }
}
