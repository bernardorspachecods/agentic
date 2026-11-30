import AgenticCore
import AppKit
import SwiftUI

/// The board section's detail column: the four status columns, the footer line for unreadable task
/// files, and the start and delete sheets. The repository choice is `BoardSidebar`, and the "+" is in the
/// window's toolbar, in `ContentView`. It renders the model and sends intents; it reads no file.
struct BoardView: View {
    @Bindable var model: BoardModel
    /// True while the board holds the keyboard, so Return, Delete and Escape reach it. A click on a card
    /// gives it the keyboard; the sidebar and the search field take it back.
    @FocusState private var boardFocused: Bool
    /// The side column widths the owner stored, read here so a reset in Settings shows at once.
    @AppStorage(SettingsKeys.boardToDoWidth) private var storedToDoWidth: Double?
    @AppStorage(SettingsKeys.boardToMergeWidth) private var storedToMergeWidth: Double?
    /// The reset widths the owner set in Settings, used where no width is dragged.
    @AppStorage(SettingsKeys.boardToDoResetWidth) private var resetToDoWidth = Int(BoardColumnWidths.defaultWidth)
    @AppStorage(SettingsKeys.boardToMergeResetWidth) private var resetToMergeWidth = Int(BoardColumnWidths.defaultWidth)
    /// The widths when a drag of a boundary began, and the widths the drag shows while it is on.
    @State private var resizeStart: BoardColumnWidths?
    @State private var resizeLive: BoardColumnWidths?

    var body: some View {
        boardContent
        // The watch belongs to the section and to a window that can be seen. The app does not have to be
        // active: the board sits beside the terminals, so it keeps up while another app has the focus.
        .onAppear {
            model.resumeWatch()
        }
        .onDisappear {
            model.pauseWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.resumeWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didChangeOcclusionStateNotification)) { _ in
            followVisibility()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didHideNotification)) { _ in
            model.pauseWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didUnhideNotification)) { _ in
            followVisibility()
        }
        .alert(Strings.deleteTaskTitle, isPresented: deleteIsPresented) {
            Button(Strings.deleteButton, role: .destructive) { model.confirmDelete() }
            Button(Strings.cancelButton, role: .cancel) { model.cancelDelete() }
        } message: {
            if let pending = model.pendingDeletion {
                Text(Strings.deleteTaskMessage(title: pending.title))
            }
        }
        // The Card menu acts on this board only while the main window is the focused scene.
        .focusedSceneValue(\.boardModel, model)
    }

    /// The copy of the dragged card that follows the pointer. It sits above the board and takes no clicks.
    @ViewBuilder
    private var dragGhost: some View {
        if let id = model.draggingID, let point = model.dragLocation, let card = model.card(id: id) {
            BoardCardView(card: card, isSelected: false, onSelect: {}, onOpen: {}, perform: { _ in })
                .frame(width: DesignSystem.boardGhostWidth)
                .boardGhost()
                .position(point)
        }
    }

    /// The arrows move the selection, Space opens its detail, Return, Delete (the Mac's Backspace, which may
    /// arrive as its character), forward Delete and Escape act as before. Every other key is left to the system.
    private func boardKey(_ press: KeyPress) -> KeyPress.Result {
        let backspace = press.characters == "\u{7F}" || press.characters == "\u{8}"
        switch press.key {
        case .upArrow: return model.pressArrow(.up) ? .handled : .ignored
        case .downArrow: return model.pressArrow(.down) ? .handled : .ignored
        case .leftArrow: return model.pressArrow(.left) ? .handled : .ignored
        case .rightArrow: return model.pressArrow(.right) ? .handled : .ignored
        case .space: return model.pressSpace() ? .handled : .ignored
        case .return: return model.pressReturn() ? .handled : .ignored
        case .delete, .deleteForward: return model.pressDelete() ? .handled : .ignored
        case .escape: return model.pressEscape() ? .handled : .ignored
        default: return backspace && model.pressDelete() ? .handled : .ignored
        }
    }

    /// Reads while a window of the app is on screen and not hidden behind others, and stops otherwise.
    private func followVisibility() {
        let seen = NSApp.windows.contains { $0.canBecomeMain && $0.isVisible && $0.occlusionState.contains(.visible) }
        if seen {
            if !model.isWatching { model.resumeWatch() }
        } else {
            model.pauseWatch()
        }
    }

    /// With no repo in the list, the board says where to add them; otherwise the columns and the footer.
    @ViewBuilder
    private var boardContent: some View {
        if model.repos.isEmpty {
            QuietEmptyState(title: Strings.noRepos, detail: Strings.addReposInSettings)
        } else {
            VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
                columnsRow
                    .padding(DesignSystem.Space.lg)
                // An overlay, so the columns keep their size while a card is dragged.
                .overlay(alignment: .bottom) {
                    if model.draggingID != nil {
                        BoardTrashZone(model: model)
                            .padding(.horizontal, DesignSystem.Space.lg)
                            .padding(.bottom, DesignSystem.Space.lg)
                    }
                }
                footer
            }
            .coordinateSpace(name: DesignSystem.boardCoordinateSpace)
            .overlay { dragGhost }
            .onPreferenceChange(BoardDropFramesKey.self) { model.dropFrames = $0 }
            .focusable()
            .focused($boardFocused)
            .onKeyPress { press in boardKey(press) }
            // Attached to the board content, not to the window, so it does not share a view with the add sheet.
            .sheet(isPresented: startIsPresented) {
                BoardStartSheet(model: model)
            }
            .sheet(isPresented: detailIsPresented) {
                if let item = model.detailItem {
                    BoardDetailSheet(model: model, item: item)
                }
            }
        }
    }

    /// The columns in a row. The row takes the width it is given, and Working takes what the side columns leave;
    /// below the row's minimum width it keeps that minimum and scrolls horizontally. The boundaries of the side
    /// columns are drag handles in the column spacing.
    private var columnsRow: some View {
        let widths = shownWidths
        let minWidth = DesignSystem.boardColumnsMinWidth(toDo: CGFloat(widths.toDo), toMerge: CGFloat(widths.toMerge))
        return GeometryReader { geometry in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: DesignSystem.Space.none) {
                    ForEach(model.columns, id: \.title) { column in
                        if column.kind == .working { resizeHandle(.toDo) }
                        if column.kind == .toMerge { resizeHandle(.toMerge) }
                        BoardColumnView(column: column, model: model, sideWidth: CGFloat(sideWidth(of: column.kind, widths))) { id in
                            model.select(card: id)
                            boardFocused = true
                        }
                    }
                }
                .frame(width: max(geometry.size.width, minWidth), height: geometry.size.height, alignment: .topLeading)
            }
        }
    }

    /// The side column widths on screen: the live ones during a drag, else the dragged ones, else the reset ones.
    private var shownWidths: BoardColumnWidths {
        resizeLive ?? storedWidths
    }

    private var storedWidths: BoardColumnWidths {
        BoardColumnWidths.resolved(
            toDo: storedToDoWidth,
            toMerge: storedToMergeWidth,
            resetToDo: Double(resetToDoWidth),
            resetToMerge: Double(resetToMergeWidth)
        )
    }

    private func sideWidth(of kind: BoardColumnKind, _ widths: BoardColumnWidths) -> Double {
        switch kind {
        case .todo: widths.toDo
        case .toMerge: widths.toMerge
        case .working: Double(DesignSystem.boardWorkingMinWidth)
        }
    }

    /// The drag handle on the boundary of `side`: its drag follows the pointer live and is stored when it ends.
    private func resizeHandle(_ side: BoardColumnSide) -> some View {
        BoardColumnResizeHandle(
            onDragChange: { translation in
                let start = resizeStart ?? storedWidths
                resizeStart = start
                resizeLive = start.applying(delta: Double(translation), to: side)
            },
            onDragEnd: { translation in
                let final = (resizeStart ?? storedWidths).applying(delta: Double(translation), to: side)
                storedToDoWidth = final.toDo
                storedToMergeWidth = final.toMerge
                resizeStart = nil
                resizeLive = nil
            }
        )
    }

    @ViewBuilder
    private var footer: some View {
        if let text = model.footer {
            Text(text)
                .textRole(.captionSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DesignSystem.Space.lg)
        }
    }

    private var startIsPresented: Binding<Bool> {
        Binding(
            get: { model.startItem != nil },
            set: { if !$0 { model.cancelStart() } }
        )
    }

    private var detailIsPresented: Binding<Bool> {
        Binding(
            get: { model.detailItem != nil },
            set: { if !$0 { model.closeDetail() } }
        )
    }

    /// True while a deletion waits for confirmation. Any way of closing the alert other than "Delete" cancels.
    private var deleteIsPresented: Binding<Bool> {
        Binding(
            get: { model.pendingDeletion != nil },
            set: { if !$0 { model.cancelDelete() } }
        )
    }
}
