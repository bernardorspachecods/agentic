import AgenticCore
import AppKit
import SwiftUI

/// The usage rows of the menu bar panel: Claude, then Codex when `showsCodex`, each with a session and a weekly
/// gauge that expands to its details, or the state that replaces them. Renders `UsageModel`; runs no
/// process.
struct UsageSection: View {
    let model: UsageModel
    /// Codex is not in use right now: its row is hidden, but the parsing and the model still carry it.
    /// Set to true to show it again.
    static let showsCodex = false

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
                UsageProviderRow(model: model, provider: .claude, name: Strings.claudeName)
                if Self.showsCodex {
                    UsageProviderRow(model: model, provider: .codex, name: Strings.codexName)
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
                Text(Strings.notConfigured)
                    .textRole(.captionSecondary)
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
                .textRole(.captionSecondary)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showsDetails) {
            UsageDetailView(model: model, provider: nil)
        }
    }
}

/// One window as a native progress bar with its percentage. The label line and the bar are one click
/// target that expands the window's details in place (`UsageWindowDetails`); a chevron at the leading
/// edge shows it. A pace that will not last to the reset turns the bar and the percentage to the
/// warning color, the only signal in the collapsed row.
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
