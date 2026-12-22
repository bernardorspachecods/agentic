import AgenticCore
import AppKit
import Observation
import SwiftUI

@MainActor
final class NewTaskPanelController {
    private let model: NewTaskModel
    private var panel: NewTaskPanel?

    init(model: NewTaskModel) {
        self.model = model
        watch()
    }

    func show(choice: AddTaskChoice, repoID: String? = nil) {
        model.beginQuickAdd(choice: choice, repoID: repoID)
    }

    func present() {
        let panel = panel ?? makePanel()
        self.panel = panel
        if panel.isVisible {
            Foreground.showPanel(panel)
            return
        }
        let shape = RoundedRectangle(cornerRadius: DesignSystem.newTaskPanelCornerRadius, style: .continuous)
        let form = NewTaskForm(model: model)
            .fixedSize()
            .background(DesignSystem.newTaskPanelBackground, in: shape)
            .clipShape(shape)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { [weak panel] size in
                panel?.fitContent(to: size)
            }
        let host = NSHostingController(rootView: form)
        panel.contentViewController = host
        panel.recenter()
        Foreground.showPanel(panel)
    }

    private func makePanel() -> NewTaskPanel {
        let panel = NewTaskPanel()
        panel.onCancel = { [model] in model.cancelAddTask() }
        return panel
    }

    private func watch() {
        withObservationTracking {
            _ = model.isAddFormOpen
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.placeChanged()
                self?.watch()
            }
        }
    }

    private func placeChanged() {
        guard !model.isAddFormOpen, let panel else { return }
        Foreground.hide(panel)
    }
}
