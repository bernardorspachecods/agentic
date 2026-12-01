import AgenticCore
import AppKit
import Observation
import SwiftUI

@MainActor
final class NewTaskPanelController {
    private let board: BoardModel
    private var panel: NewTaskPanel?

    init(board: BoardModel) {
        self.board = board
        watch()
    }

    func show(choice: AddTaskChoice, repoID: String? = nil) {
        board.beginAddTaskInPanel(choice: choice, repoID: repoID)
    }

    func present() {
        let panel = panel ?? makePanel()
        self.panel = panel
        if panel.isVisible {
            Foreground.showPanel(panel)
            return
        }
        let shape = RoundedRectangle(cornerRadius: DesignSystem.newTaskPanelCornerRadius, style: .continuous)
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
