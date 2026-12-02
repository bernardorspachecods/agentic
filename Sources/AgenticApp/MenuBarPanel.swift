import AgenticCore
import AppKit
import SwiftUI

struct UsageMenuLabel: View {
    let keepAwake: KeepAwakeModel

    var body: some View {
        MenuBarIcon.glyph(holding: keepAwake.isHolding)
            .accessibilityLabel(Strings.menuBarLabel)
    }
}

struct MenuBarPanel: View {
    let usage: UsageModel
    let repos: ReposModel
    let sections: SectionModel
    let board: BoardModel
    let newTask: NewTaskPanelController
    let voiceNote: VoiceNoteModel
    @State private var panelWindow = MenuPanelWindow()
    @AppStorage(SettingsKeys.menuBarAction) private var storedAction = MenuBarAction.default.storageValue
    @State private var hideCount = 0
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
            UsageSection(model: usage)
                .id(hideCount)
            separator
            actionSection
            separator
            ForEach(action.otherActions, id: \.self) { other in
                Button(Strings.menuBarButtonTitle(other)) {
                    panelWindow.close()
                    newTask.show(choice: other.choice)
                }
                .buttonStyle(MenuRowButtonStyle())
                .disabled(!isEnabled(other, .button, folderAvailable: repos.hasAvailableRepo))
            }
            Button(Strings.openBoard) {
                panelWindow.close()
                sections.select(.board)
                show(AgenticWindow.main)
            }
            .buttonStyle(MenuRowButtonStyle())
            Button(Strings.openNotes) {
                panelWindow.close()
                sections.select(.notes)
                show(AgenticWindow.main)
            }
            .buttonStyle(MenuRowButtonStyle())
            Button(Strings.arrangeTmuxWindows) {
                panelWindow.close()
                arrangeTmuxWindows()
            }
            .buttonStyle(MenuRowButtonStyle())
            Button {
                panelWindow.close()
                voiceNote.openNote()
            } label: {
                menuActionLabel(
                    Strings.voiceNoteMenuTitle,
                    shortcut: voiceNote.hotKeyUnavailable ? Strings.shortcutUnavailable : Strings.voiceNoteMenuShortcut
                )
            }
            .buttonStyle(MenuRowButtonStyle())
        }
        .padding(.horizontal, DesignSystem.menuPanelHorizontalInset)
        .padding(.top, DesignSystem.menuPanelTopInset)
        .padding(.bottom, DesignSystem.menuPanelBottomInset)
        .frame(width: DesignSystem.menuPanelWidth, alignment: .leading)
        .background(MenuPanelWindowCapture(handle: panelWindow))
        .onAppear {
            usage.panelOpened()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            if let window = note.object as? NSWindow, window === panelWindow.window {
                panelWindow.pinOrigin()
            }
            usage.panelOpened()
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
                        run(action, in: repo)
                    }
                    .buttonStyle(MenuRowButtonStyle())
                    .disabled(!isEnabled(action, .repoRow, folderAvailable: repo.isAvailable))
                }
            }
        }
    }

    private var action: MenuBarAction {
        MenuBarAction(stored: storedAction)
    }

    private func run(_ action: MenuBarAction, in repo: Repo) {
        switch action {
        case .session: repos.openSession(.standard, in: repo)
        case .start, .note: newTask.show(choice: action.choice, repoID: repo.id)
        }
    }

    private func isEnabled(_ action: MenuBarAction, _ control: MenuBarControl, folderAvailable: Bool) -> Bool {
        action.isEnabled(
            at: control,
            repoFolderAvailable: folderAvailable,
            launching: repos.isLaunching,
            sheetOpen: board.addPresentation == .sheet,
            startRunning: board.isStarting
        )
    }

    private func menuActionLabel(_ title: String, shortcut: String) -> some View {
        HStack(spacing: DesignSystem.Space.sm) {
            Text(title)
            Spacer()
            Text(shortcut)
                .textRole(.captionSecondary)
        }
    }

    private func arrangeTmuxWindows() {
        let folders = repos.repos.map(\.path)
        guard let message = ITermGridArrange.arrange(grid: TerminalSettings.windowGrid(), repoFolders: folders) else { return }
        PanelLaunchAlert.present(message)
    }

    private func show(_ windowID: String) {
        openWindow(id: windowID)
        Foreground.activateApp()
    }
}
