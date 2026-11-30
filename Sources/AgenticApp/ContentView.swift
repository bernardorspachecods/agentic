import AgenticCore
import SwiftUI

/// The main window, titled "Agentic" (its toolbar shows the app icon instead of the title text). It holds one split view for both sections, chosen with the
/// segmented control in the toolbar: the notes or the board. The sidebar column shows the section's
/// sidebar and the detail column its content; the split view itself is never rebuilt on a switch, so
/// the sidebar keeps its width and the control keeps its place. The "+" after the section control adds a note
/// or a to-do, whichever section is shown. The "New To-do" sheet belongs to the window, so it shows whichever section is
/// selected. The board's error alert belongs to the window too, and shows only when no form or board sheet is open: each shows its own message.
struct ContentView: View {
    @Bindable var model: NotesModel
    /// The one board of the app: the board section shows it, and "New To-do from Selection" opens its sheet here.
    @Bindable var board: BoardModel
    @Bindable var sections: SectionModel
    /// The Daily document, daily.md in the agentic repo, shown from the Notes sidebar.
    let daily: DailyModel
    /// The repos collapsed in the sidebar, shared by the Notes and Board sidebars.
    let expansion: RepoExpansion
    /// Keep Awake: the toolbar glyph's middle stroke is blue while it holds the Mac.
    let keepAwake: KeepAwakeModel
    /// The repo list: the Board's "+" is enabled by whether a repo folder exists, whether or not the Board was loaded.
    let repos: ReposModel

    var body: some View {
        NavigationSplitView {
            Group {
                switch sections.selected {
                case .notes:
                    NotesSidebar(model: model, expansion: expansion)
                case .board:
                    BoardSidebar(model: board, expansion: expansion)
                }
            }
            // Each section's sidebar is a new list: SwiftUI must not reuse the other section's outline rows.
            .id(sections.selected)
            .navigationSplitViewColumnWidth(
                min: DesignSystem.sidebarMinWidth,
                ideal: DesignSystem.sidebarIdealWidth,
                max: DesignSystem.sidebarMaxWidth
            )
        } detail: {
            Group {
                switch sections.selected {
                case .notes:
                    NotesView(model: model, daily: daily, board: board)
                case .board:
                    BoardView(model: board)
                }
            }
            // The "+" sits in the detail column's toolbar; macOS draws it right after the section control.
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    addButton
                }
            }
        }
        .frame(minWidth: DesignSystem.windowMinWidth, minHeight: DesignSystem.windowMinHeight)
        .navigationTitle(BuildChannel.current.windowTitle(base: AgenticInfo.appName))
        .background(ForegroundWindowHook())
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                appIcon
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .navigation) {
                sectionPicker
            }
        }
        // Leaving the Notes section saves Daily's pending text, as the app does for a note it leaves.
        .onChange(of: sections.selected) { old, _ in
            if old == .notes { daily.flush() }
        }
        .sheet(isPresented: addIsPresented) {
            BoardAddSheet(model: board, presentation: .sheet)
        }
        .alert(Strings.errorTitle, isPresented: messageIsPresented) {
            Button(Strings.okButton) { board.dismissMessage() }
        } message: {
            Text(board.message ?? "")
        }
    }

    /// The menu bar glyph at the leading side of the toolbar, where the title text was. It is a template,
    /// so it takes the toolbar's label color in light and dark. The window keeps its title "Agentic" for
    /// the Window menu, Mission Control and accessibility. A development build adds the DEV pill after it.
    private var appIcon: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            MenuBarIcon.glyph(holding: keepAwake.isHolding)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: DesignSystem.toolbarIconSize, height: DesignSystem.toolbarIconSize)
                .accessibilityLabel(Strings.appIconLabel)
            if BuildChannel.current.isDevelopment {
                devPill
            }
        }
        .padding(.leading, DesignSystem.toolbarIconLeading)
    }

    /// The small orange "DEV" capsule that marks a development build, so it is never taken for the installed app.
    private var devPill: some View {
        Text(BuildChannel.labelText)
            .textRole(.devBadge)
            .padding(.horizontal, DesignSystem.Space.xs)
            .padding(.vertical, DesignSystem.Space.hairline)
            .devBadgeBackground()
            .fixedSize()
            .help(Strings.devBuildHelp)
            .accessibilityLabel(Strings.devBuildHelp)
    }

    /// The native segmented control at the leading side of the toolbar, after the glyph and the DEV pill: "Notes" and "Board".
    private var sectionPicker: some View {
        Picker(Strings.sectionsLabel, selection: sectionBinding) {
            ForEach(AppSection.allCases) { section in
                Text(section.title).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    /// The "+" after the section control: "New Note" on Notes, "New To-do" on Board.
    /// Disabled while the section has no repo whose folder exists to put the new item in.
    private var addButton: some View {
        Button(addTitle, systemImage: "plus", action: addAction)
            .labelStyle(.iconOnly)
            .help(addTitle)
            .disabled(sections.selected == .notes ? model.availableRepos.isEmpty : !repos.hasAvailableRepo)
    }

    private var addTitle: String {
        sections.selected == .notes ? Strings.newNote : Strings.addTask
    }

    private func addAction() {
        switch sections.selected {
        case .notes: board.beginAddTask(model.newNoteDraft)
        case .board: board.beginAddTask()
        }
    }

    private var sectionBinding: Binding<AppSection> {
        Binding(get: { sections.selected }, set: { sections.select($0) })
    }

    /// True while the "New To-do" sheet is shown. Closing it by any other way cancels.
    private var addIsPresented: Binding<Bool> {
        Binding(
            get: { board.isAddPresented },
            set: { if !$0 { board.cancelAddTask() } }
        )
    }

    /// The window's alert shows the board's message only when no form or board sheet is open; each of those shows it itself.
    private var messageIsPresented: Binding<Bool> {
        Binding(
            get: {
                board.addPresentation.showsMessageInWindow(
                    hasMessage: board.message != nil,
                    // The board's sheets exist only in the Board section, so in Notes the alert shows the message.
                    boardSheetOpen: board.isBoardSheetOpen && sections.selected == .board
                )
            },
            set: { if !$0 { board.dismissMessage() } }
        )
    }
}
