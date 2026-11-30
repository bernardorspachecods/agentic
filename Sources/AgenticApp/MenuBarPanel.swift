import AgenticCore
import AppKit
import SwiftUI

/// The menu bar item's label: the app's glyph, its middle stroke blue while Keep Awake holds the Mac.
/// The label holds no English text of its own. Without the glyph file (the app was not built by
/// `scripts/build-app.sh`) it falls back to an SF Symbol.
struct UsageMenuLabel: View {
    let keepAwake: KeepAwakeModel

    var body: some View {
        MenuBarIcon.glyph(holding: keepAwake.isHolding)
            .accessibilityLabel(Strings.menuBarLabel)
    }
}

/// The panel behind the menu bar item: usage rows, then the chosen menu bar action with one row per repo, the
/// other two actions as buttons, then actions for the main window. Renders the models and sends intents; it runs
/// no process itself. Actions close the panel first, as a native menu does; a launch error then shows as an alert.
struct MenuBarPanel: View {
    let usage: UsageModel
    let repos: ReposModel
    let sections: SectionModel
    let board: BoardModel
    /// Shows the "New To-do" form in its own floating panel, over any section, on the choice a row or button asks for.
    let newTask: NewTaskPanelController
    let voiceNote: VoiceNoteModel
    @State private var panelWindow = MenuPanelWindow()
    /// The menu bar action the owner chose in Settings. Read at each render, so a change shows at once, even though
    /// the content of this panel is kept alive between openings.
    @AppStorage(SettingsKeys.menuBarAction) private var storedAction = MenuBarAction.default.storageValue
    /// Changes each time the panel hides. The usage rows carry `.id(hideCount)`, so their state (which
    /// rows are expanded, an open popover) is dropped and the panel always opens collapsed: the
    /// content of a menu bar item is kept alive between openings, so without this it would remember.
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
        // `onAppear` of a window-style menu bar item can fire only once, so the panel also reacts
        // to its window becoming key each time it opens. `panelOpened` only refreshes stale data
        // and the throttle limits it, so an extra call is harmless.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            usage.panelOpened()
        }
        // The panel hides when an action closes it, when the owner clicks elsewhere or presses Escape:
        // it loses key status, or stops being visible. Either one collapses the rows for next time.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { note in
            collapseIfPanel(note)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didChangeOcclusionStateNotification)) { note in
            collapseIfPanel(note, onlyWhenHidden: true)
        }
    }

    /// Resets the rows' state when `note` is about this panel's own window (and, for an occlusion
    /// change, only when the window is no longer visible).
    private func collapseIfPanel(_ note: Notification, onlyWhenHidden: Bool = false) {
        guard let window = note.object as? NSWindow, window === panelWindow.window else { return }
        if onlyWhenHidden && window.occlusionState.contains(.visible) { return }
        hideCount += 1
    }

    /// A separator with the space a native menu leaves around it.
    private var separator: some View {
        Divider()
            .padding(.vertical, DesignSystem.menuSeparatorInset)
    }

    /// The chosen action's header, over one row per repo. Each row is disabled as `isEnabled` decides for its repo.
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

    /// The action the owner chose in Settings.
    private var action: MenuBarAction {
        MenuBarAction(stored: storedAction)
    }

    /// Open Claude opens the repo's session at once; Start Task and New Note ask the New To-do panel for their choice
    /// and this repo.
    private func run(_ action: MenuBarAction, in repo: Repo) {
        switch action {
        case .session: repos.openSession(.standard, in: repo)
        case .start, .note: newTask.show(choice: action.choice, repoID: repo.id)
        }
    }

    /// Whether the control for `action` can be pressed now: `MenuBarAction.isEnabled`, with this panel's state.
    private func isEnabled(_ action: MenuBarAction, _ control: MenuBarControl, folderAvailable: Bool) -> Bool {
        action.isEnabled(
            at: control,
            repoFolderAvailable: folderAvailable,
            launching: repos.isLaunching,
            sheetOpen: board.addPresentation == .sheet,
            startRunning: board.isStarting
        )
    }

    /// A menu action's title, with its shortcut (or the note that it is unavailable) at the trailing side.
    private func menuActionLabel(_ title: String, shortcut: String) -> some View {
        HStack(spacing: DesignSystem.Space.sm) {
            Text(title)
            Spacer()
            Text(shortcut)
                .textRole(.captionSecondary)
        }
    }

    /// Brings a window forward, reopening it when it was closed.
    private func show(_ windowID: String) {
        openWindow(id: windowID)
        Foreground.activateApp()
    }
}
