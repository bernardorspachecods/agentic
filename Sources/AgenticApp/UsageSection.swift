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
        if model.error == .cliNotFound {
            Text(Strings.codexBarMissing)
                .textRole(.caption)
            Button(Strings.openCodexBarSite) {
                NSWorkspace.shared.open(UsageModel.siteURL)
            }
            .controlSize(.small)
        } else {
            if model.snapshot != nil {
                ForEach(model.visibility.providers, id: \.self) { provider in
                    UsageProviderRow(model: model, provider: provider, name: Strings.providerName(provider))
                }
            }
            if model.error != nil {
                UsageUnavailableLine(model: model)
            } else if model.snapshot == nil {
                HStack(spacing: DesignSystem.usageLineSpacing) {
                    ProgressView()
                        .controlSize(.small)
                    Text(Strings.usageLoading)
                        .textRole(.captionSecondary)
                }
            }
        }
    }
}

private struct UsageProviderRow: View {
    let model: UsageModel
    let provider: UsageProvider
    let name: String
    @State private var showsDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
            Button {
                showsDetails.toggle()
            } label: {
                Text(name)
                    .textRole(.groupTitle)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showsDetails) {
                UsageDetailView(model: model, provider: provider)
            }
            if let usage = model.usage(for: provider) {
                UsageGauge(label: Strings.sessionWindow, window: usage.session, pace: usage.sessionPace)
                UsageGauge(label: Strings.weeklyWindow, window: usage.weekly, pace: usage.weeklyPace)
            } else {
                Text(model.failed(provider) ? Strings.providerFailed : Strings.notConfigured)
                    .textRole(.captionSecondary)
            }
        }
    }
}

private struct UsageUnavailableLine: View {
    let model: UsageModel
    @State private var showsDetails = false

    var body: some View {
        Button {
            showsDetails.toggle()
        } label: {
            Label(Strings.usageUnavailable, systemImage: "exclamationmark.circle")
                .textRole(.captionSecondary)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showsDetails) {
            UsageDetailView(model: model, provider: nil)
        }
    }
}

private struct UsageGauge: View {
    let label: String
    let window: UsageWindow?
    let pace: UsagePace?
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
        pace.map { !$0.willLastToReset } ?? false
    }
}
