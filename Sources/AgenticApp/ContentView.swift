import SwiftUI

/// The main window, titled "Agentic". It holds one split view for both sections, chosen with the
/// segmented control in the toolbar: the notes or the board. The sidebar column shows the section's
/// sidebar and the detail column its content; the split view itself is never rebuilt on a switch, so
/// the sidebar keeps its width and the control keeps its place. The "Add To-do" sheet and the board's
/// error alert belong to the window, so they show whichever section is selected.
struct ContentView: View {
    @Bindable var model: NotesModel
    /// The one board of the app: the board section shows it, and "Add Selection to Board" opens its sheet here.
    @Bindable var board: BoardModel
    @Bindable var sections: SectionModel

    var body: some View {
        NavigationSplitView {
            Group {
                switch sections.selected {
                case .notes:
                    NotesSidebar(model: model)
                case .board:
                    BoardSidebar(model: board)
                }
            }
            .navigationSplitViewColumnWidth(
                min: DesignSystem.sidebarMinWidth,
                ideal: DesignSystem.sidebarIdealWidth,
                max: DesignSystem.sidebarMaxWidth
            )
        } detail: {
            switch sections.selected {
            case .notes:
                NotesView(model: model)
            case .board:
                BoardView(model: board)
            }
        }
        .frame(minWidth: DesignSystem.windowMinWidth, minHeight: DesignSystem.windowMinHeight)
        .toolbar {
            sectionPicker
            if sections.selected == .board && !board.repos.isEmpty {
                BoardToolbar(model: board)
            }
        }
        .sheet(isPresented: addIsPresented) {
            BoardAddSheet(model: board)
        }
        .alert(Strings.errorTitle, isPresented: messageIsPresented) {
            Button(Strings.okButton) { board.dismissMessage() }
        } message: {
            Text(board.message ?? "")
        }
    }

    /// The native segmented control in the center of the toolbar: "Notes" and "Board".
    private var sectionPicker: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Picker(Strings.sectionsLabel, selection: sectionBinding) {
                ForEach(AppSection.allCases) { section in
                    Text(section.title).tag(section)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var sectionBinding: Binding<AppSection> {
        Binding(get: { sections.selected }, set: { sections.select($0) })
    }

    /// True while the "Add To-do" sheet is shown. Closing it by any other way cancels.
    private var addIsPresented: Binding<Bool> {
        Binding(
            get: { board.isAddPresented },
            set: { if !$0 { board.cancelAddTask() } }
        )
    }

    private var messageIsPresented: Binding<Bool> {
        Binding(
            get: { board.message != nil },
            set: { if !$0 { board.dismissMessage() } }
        )
    }
}
