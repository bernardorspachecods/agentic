import AgenticCore
import AppKit
import SwiftUI

/// The menu bar item's label: an SF Symbol only, with a distinct symbol while some window will not
/// last until its reset. The label holds no English text of its own.
struct UsageMenuLabel: View {
    let usage: UsageModel

    var body: some View {
        Image(systemName: usage.needsAttention ? "exclamationmark.triangle.fill" : "gauge.with.dots.needle.50percent")
            .foregroundStyle(usage.needsAttention ? DesignSystem.usageWarning : Color.primary)
            .accessibilityLabel(Strings.menuBarLabel)
    }
}

/// The panel behind the menu bar item: the usage rows, one "Open Claude" per repo, then the main
/// window action. Renders the models and sends intents; it runs no process itself.
struct MenuBarPanel: View {
    let usage: UsageModel
    let repos: ReposModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let message = repos.panelErrorMessage {
                launchError(message)
                    .padding(.bottom, DesignSystem.menuPanelSpacing)
            }
            UsageSection(model: usage)
            separator
            openClaudeSection
            separator
            Button(Strings.openAgentic) {
                openMainWindow()
            }
            .buttonStyle(MenuRowButtonStyle())
        }
        .padding(.horizontal, DesignSystem.menuPanelHorizontalInset)
        .padding(.top, DesignSystem.menuPanelTopInset)
        .padding(.bottom, DesignSystem.menuPanelBottomInset)
        .frame(width: DesignSystem.menuPanelWidth, alignment: .leading)
        .onAppear {
            usage.panelOpened()
        }
        // `onAppear` of a window-style menu bar item can fire only once, so the panel also reacts
        // to its window becoming key each time it opens. `panelOpened` only refreshes stale data
        // and the throttle limits it, so an extra call is harmless.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            usage.panelOpened()
        }
    }

    /// A separator with the space a native menu leaves around it.
    private var separator: some View {
        Divider()
            .padding(.vertical, DesignSystem.menuSeparatorInset)
    }

    private var openClaudeSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.menuRowSpacing) {
            Text(Strings.openClaude)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.vertical, DesignSystem.menuRowVerticalInset)
            if repos.repos.isEmpty {
                Text(Strings.menuNoRepos)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, DesignSystem.menuRowVerticalInset)
            } else {
                ForEach(repos.repos) { repo in
                    Button(Strings.openClaudeIn(repo.name)) {
                        repos.openClaude(repo, fromPanel: true)
                    }
                    .buttonStyle(MenuRowButtonStyle())
                    .disabled(!repos.canOpen(repo))
                }
            }
        }
    }

    /// A failed launch started here: the message stays in the panel until dismissed, because the
    /// main window may be closed.
    private func launchError(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.usageLineSpacing) {
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(Strings.dismissButton) {
                repos.dismissPanelError()
            }
            .controlSize(.small)
        }
    }

    /// Brings the main window forward, reopening it when it was closed.
    private func openMainWindow() {
        openWindow(id: AgenticWindow.main)
        NSApplication.shared.activate()
    }
}
