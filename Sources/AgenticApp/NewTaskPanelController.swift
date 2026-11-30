import AppKit
import Observation
import SwiftUI

/// Owns the "New Task…" panel for the app's life. The panel hosts `BoardAddSheet` on the board's model, and the
/// form's place is `BoardModel.addPresentation`. The panel closes when that place stops being the panel: after a
/// successful Add or Start, on Cancel or Escape, and after a pending error's OK. Losing key status keeps it open.
/// Created once, at app level, like `PanelLaunchAlert`.
@MainActor
final class NewTaskPanelController {
    private let board: BoardModel
    private var panel: NewTaskPanel?

    init(board: BoardModel) {
        self.board = board
        watch()
    }

    /// The "New Task…" entry. The board decides (`BoardModel.beginAddTaskInPanel`): it opens the form empty, or brings
    /// the open one forward, and calls `present()` for either. Nothing opens while the sheet is open or a start runs.
    func show() {
        board.beginAddTaskInPanel()
    }

    /// Shows the panel with the form the board has: opens it, or brings the open one forward with its form and text as
    /// they are, without re-centering it. The board calls it through the closure `AgenticMain` wires.
    func present() {
        let panel = panel ?? makePanel()
        self.panel = panel
        if panel.isVisible {
            Foreground.showPanel(panel)
            return
        }
        // The panel has no title bar, so the form draws the window background with its corners; its heading sits at the
        // sheet's normal top inset.
        let shape = RoundedRectangle(cornerRadius: DesignSystem.newTaskPanelCornerRadius, style: .continuous)
        // The window takes the form's size as the form reports it when its rows change (Add and Start). The hosting
        // controller does not size the window itself: its preferred-size feedback overflowed the stack when the Add form's rows changed.
        let form = BoardAddSheet(model: board, presentation: .panel)
            .fixedSize()
            .background(DesignSystem.newTaskPanelBackground, in: shape)
            .clipShape(shape)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { [weak panel] size in
                panel?.fitContent(to: size)
            }
        let host = NSHostingController(rootView: form)
        panel.contentViewController = host
        Foreground.placePanel(panel)
        Foreground.showPanel(panel)
    }

    private func makePanel() -> NewTaskPanel {
        let panel = NewTaskPanel()
        panel.onCancel = { [board] in board.cancelAddTask() }
        return panel
    }

    /// Arms one observation of the form's place. The panel closes after the change is complete, then the observation
    /// is armed again, as `PanelLaunchAlert` does.
    private func watch() {
        withObservationTracking {
            _ = board.addPresentation
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.placeChanged()
                self?.watch()
            }
        }
    }

    private func placeChanged() {
        guard board.addPresentation != .panel, let panel else { return }
        Foreground.hide(panel)
    }
}
