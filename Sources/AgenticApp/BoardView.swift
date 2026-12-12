import AgenticCore
import AppKit
import SwiftUI

struct BoardView: View {
    @Bindable var model: BoardModel
    @FocusState private var boardFocused: Bool

    var body: some View {
        boardContent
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
        .focusedSceneValue(\.boardModel, model)
    }

    private func boardKey(_ press: KeyPress) -> KeyPress.Result {
        switch press.key {
        case .upArrow: return model.pressArrow(.up) ? .handled : .ignored
        case .downArrow: return model.pressArrow(.down) ? .handled : .ignored
        case .space: return model.pressSpace() ? .handled : .ignored
        case .return: return model.pressReturn() ? .handled : .ignored
        case .escape: return model.pressEscape() ? .handled : .ignored
        default: return .ignored
        }
    }

    private func followVisibility() {
        let seen = NSApp.windows.contains { $0.canBecomeMain && $0.isVisible && $0.occlusionState.contains(.visible) }
        if seen {
            if !model.isWatching { model.resumeWatch() }
        } else {
            model.pauseWatch()
        }
    }

    @ViewBuilder
    private var boardContent: some View {
        if model.repos.isEmpty {
            QuietEmptyState(title: Strings.noRepos, detail: Strings.addReposInSettings)
        } else {
            BoardListView(model: model) { id in
                model.select(card: id)
                boardFocused = true
            }
            .padding(DesignSystem.Space.lg)
            .focusable()
            .focused($boardFocused)
            .onKeyPress { press in boardKey(press) }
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
}
