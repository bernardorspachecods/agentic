import AgenticCore
import AppKit
import SwiftUI

/// The usage footer at the bottom of the sidebar, in both modes: Claude then Codex, each with a
/// session and a weekly gauge and their pace captions. Renders `UsageModel`; runs no process.
struct UsageFooter: View {
    let model: UsageModel

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageRowSpacing) {
            content
        }
        .padding(DesignSystem.usageFooterInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bar)
    }

    @ViewBuilder
    private var content: some View {
        if model.error == .cliNotFound {
            Text(Strings.codexBarMissing)
                .font(.caption)
            Button(Strings.openCodexBarSite) {
                NSWorkspace.shared.open(UsageModel.siteURL)
            }
            .controlSize(.small)
        } else {
            if model.snapshot != nil {
                UsageProviderRow(model: model, provider: .claude, name: Strings.claudeName)
                UsageProviderRow(model: model, provider: .codex, name: Strings.codexName)
            }
            if model.error != nil {
                UsageUnavailableLine(model: model)
            } else if model.snapshot == nil {
                HStack(spacing: DesignSystem.usageLineSpacing) {
                    ProgressView()
                        .controlSize(.small)
                    Text(Strings.usageLoading)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// One provider: its name (a button that opens the details) and its two gauges.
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
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showsDetails) {
                UsageDetailView(model: model, provider: provider)
            }
            if let usage = model.usage(for: provider) {
                UsageGauge(label: Strings.sessionWindow, window: usage.session, pace: usage.sessionPace)
                UsageGauge(label: Strings.weeklyWindow, window: usage.weekly, pace: usage.weeklyPace)
            } else {
                Text(Strings.notConfigured)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// The failure line: the reason is in its popover, and the last good values stay above it.
private struct UsageUnavailableLine: View {
    let model: UsageModel
    @State private var showsDetails = false

    var body: some View {
        Button {
            showsDetails.toggle()
        } label: {
            Label(Strings.usageUnavailable, systemImage: "exclamationmark.circle")
                .font(.caption)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .popover(isPresented: $showsDetails) {
            UsageDetailView(model: model, provider: nil)
        }
    }
}

/// One window as a native progress bar with its percentage, and under it the pace caption. A pace
/// that will not last to the reset turns the gauge and its caption to the warning color.
private struct UsageGauge: View {
    let label: String
    let window: UsageWindow?
    let pace: UsagePace?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
            if let window {
                ProgressView(value: UsageFormat.barValue(window.usedPercent), total: 100) {
                    HStack {
                        Text(label)
                        Spacer()
                        Text(Strings.percent(UsageFormat.percent(window.usedPercent)))
                            .monospacedDigit()
                    }
                    .font(.caption)
                }
                .tint(isLate ? DesignSystem.usageWarning : Color.accentColor)
                if let pace {
                    Text(Strings.paceCaption(pace))
                        .font(.caption)
                        .foregroundStyle(isLate ? DesignSystem.usageWarning : Color.secondary)
                }
            } else {
                Text(label)
                    .font(.caption)
                Text(Strings.noWindowData)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var isLate: Bool {
        pace.map { !$0.willLastToReset } ?? false
    }
}
