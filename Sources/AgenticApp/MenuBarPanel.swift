import AgenticCore
import AppKit
import SwiftUI

struct UsageMenuLabel: View {
    let keepAwake: KeepAwakeModel
    let lidClosed: LidClosedModel
    let sidePanel: SidePanelModel
    let sidePanelController: SidePanelController
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        MenuBarIcon.glyph(holding: keepAwake.isHolding, lidClosed: lidClosed.isOn)
            .accessibilityLabel(Strings.menuBarLabel)
            .onAppear {
                let openSettingsAction = self.openSettings
                WindowOpener.reopen = { [sidePanel, sidePanelController] in
                    switch ReopenTarget.choose(sidePanelEnabled: sidePanel.isEnabled) {
                    case .sidePanel: sidePanelController.openWithFocus()
                    case .settings:
                        openSettingsAction()
                        Foreground.activateApp()
                    }
                }
            }
    }
}

struct MenuBarPanel: View {
    let usage: UsageModel
    let repos: ReposModel
    let newTaskModel: NewTaskModel
    let newTask: NewTaskPanelController
    let devlabLights: DevlabLightsModel
    @State private var panelWindow = MenuPanelWindow()
    @AppStorage(SettingsKeys.menuBarAction) private var storedAction = MenuBarAction.default.storageValue
    @State private var hideCount = 0
    @AppStorage(SettingsKeys.menuShowsArrangeWindows) private var showsArrangeWindows = false

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
            UsageSection(model: usage)
                .id(hideCount)
            separator
            controlSection
            separator
            actionSection
        }
        .padding(.horizontal, DesignSystem.menuPanelHorizontalInset)
        .padding(.top, DesignSystem.menuPanelTopInset)
        .padding(.bottom, DesignSystem.menuPanelBottomInset)
        .frame(width: DesignSystem.menuPanelWidth, alignment: .leading)
        .background(MenuPanelWindowCapture(handle: panelWindow))
        .onAppear {
            usage.refresh(.panelOpened)
            devlabLights.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            if let window = note.object as? NSWindow, window === panelWindow.window {
                panelWindow.pinOrigin()
                devlabLights.refresh()
            }
            usage.refresh(.panelOpened)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { note in
            collapseIfPanel(note)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didChangeOcclusionStateNotification)) { note in
            collapseIfPanel(note, onlyWhenHidden: true)
        }
    }

    private func collapseIfPanel(_ note: Notification, onlyWhenHidden: Bool = false) {
        guard let window = note.object as? NSWindow, window === panelWindow.window else { return }
        if onlyWhenHidden && window.occlusionState.contains(.visible) { return }
        panelWindow.unpin()
        hideCount += 1
    }

    private var separator: some View {
        Divider()
            .padding(.vertical, DesignSystem.menuSeparatorInset)
    }

    private var controlSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.menuRowSpacing) {
            Text(Strings.menuControlsTitle)
                .textRole(.groupTitle)
                .padding(.vertical, DesignSystem.menuRowVerticalInset)
            HStack {
                Text(Strings.devlabLightsMenuToggle)
                    .textRole(.menuRow)
                Spacer()
                DevlabLightsToggle(title: Strings.devlabLightsMenuToggle, lights: devlabLights)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
            }
            .padding(.vertical, DesignSystem.menuRowVerticalInset)
            if let failure = devlabLights.failure {
                Text(Strings.devlabFailure(failure))
                    .textRole(.bodySecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, DesignSystem.menuRowVerticalInset)
            }
            if showsArrangeWindows {
                Button(Strings.arrangeWindows) {
                    panelWindow.close()
                    arrangeWindows()
                }
                .buttonStyle(MenuRowButtonStyle())
            }
        }
    }

    private var actionSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.menuRowSpacing) {
            Text(Strings.menuBarActionTitle(action))
                .textRole(.groupTitle)
                .padding(.vertical, DesignSystem.menuRowVerticalInset)
            if repos.repos.isEmpty {
                Text(Strings.menuNoRepos)
                    .textRole(.bodySecondary)
                    .padding(.vertical, DesignSystem.menuRowVerticalInset)
            } else {
                ForEach(repos.repos) { repo in
                    Button(repo.name) {
                        panelWindow.close()
                        newTask.show(choice: action.choice, repoID: repo.id)
                    }
                    .buttonStyle(MenuRowButtonStyle())
                    .disabled(!MenuBarAction.isEnabled(
                        repoFolderAvailable: repo.isAvailable, startRunning: newTaskModel.isStarting
                    ))
                }
            }
        }
    }

    private var action: MenuBarAction {
        MenuBarAction(stored: storedAction)
    }

    private func arrangeWindows() {
        let request = ArrangeRequest(grid: TerminalSettings.windowGrid(), screen: .pointer)
        Task {
            guard let message = await WindowArranger.shared.submit(.arrange(request)) else { return }
            PanelLaunchAlert.present(message)
        }
    }
}
