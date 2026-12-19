import AgenticCore
import SwiftUI

struct ContentView: View {
    @Bindable var model: NotesModel
    @Bindable var board: BoardModel
    @Bindable var sections: SectionModel
    let daily: TextFileModel
    let expansion: RepoExpansion
    let keepAwake: KeepAwakeModel
    let lidClosed: LidClosedModel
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
            .id(sections.selected)
            .toolbar {
                ToolbarSpacer(.flexible)
                ToolbarItem {
                    appIcon
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarSpacer(.flexible)
            }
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
                sectionPicker
            }
        }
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

    private var appIcon: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            MenuBarIcon.glyph(holding: keepAwake.isHolding, lidClosed: lidClosed.isOn)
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

    private var sectionPicker: some View {
        Picker(Strings.sectionsLabel, selection: sectionBinding) {
            ForEach(AppSection.allCases) { section in
                Text(section.title).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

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

    private var addIsPresented: Binding<Bool> {
        Binding(
            get: { board.isAddPresented },
            set: { if !$0 { board.cancelAddTask() } }
        )
    }

    private var messageIsPresented: Binding<Bool> {
        Binding(
            get: {
                board.addPresentation.showsMessageInWindow(
                    hasMessage: board.message != nil,
                    boardSheetOpen: board.isBoardSheetOpen && sections.selected == .board
                )
            },
            set: { if !$0 { board.dismissMessage() } }
        )
    }
}
