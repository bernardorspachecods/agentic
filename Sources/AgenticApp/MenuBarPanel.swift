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

/// The panel behind the menu bar item: usage rows, one "Open Claude" per repo, then actions for the
/// main window. Renders the models and sends intents; it runs no process itself. Actions close the
/// panel first, as a native menu does; a launch error then shows as an alert.
struct MenuBarPanel: View {
    let usage: UsageModel
    let repos: ReposModel
    let sections: SectionModel
    let board: BoardModel
    /// "New Task…" shows the "Add To-do" form in its own floating panel, over any section.
    let newTask: NewTaskPanelController
    let voiceNote: VoiceNoteModel
    @State private var panelWindow = MenuPanelWindow()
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
            openClaudeSection
            separator
            Button(Strings.newTask) {
                panelWindow.close()
                newTask.show()
            }
            .buttonStyle(MenuRowButtonStyle())
            // Enabled when a repo folder exists, whatever section is shown; not while the form is open or a start runs.
            .disabled(!repos.hasAvailableRepo || board.addPresentation.isOpen || board.isStarting)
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
                voiceNote.toggle()
            } label: {
                menuActionLabel(
                    Strings.voiceNoteMenuTitle,
                    shortcut: voiceNote.hotKeyUnavailable ? Strings.shortcutUnavailable : Strings.voiceNoteMenuShortcut
                )
            }
            .buttonStyle(MenuRowButtonStyle())
            Button {
                panelWindow.close()
                voiceNote.startTyping()
            } label: {
                menuActionLabel(
                    Strings.typeNoteMenuTitle,
                    shortcut: voiceNote.typeHotKeyUnavailable ? Strings.shortcutUnavailable : Strings.typeNoteMenuShortcut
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

    private var openClaudeSection: some View {
        VStack(alignment: .leading, spacing: DesignSystem.menuRowSpacing) {
            Text(Strings.openClaude)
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
                        repos.openClaude(repo)
                    }
                    .buttonStyle(MenuRowButtonStyle())
                    .disabled(!repos.canOpen(repo))
                }
            }
        }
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
