import AppKit
import SwiftUI

/// The board section's detail column: the four status columns, the footer line for unreadable task
/// files, and the start and delete sheets. The repository choice is `BoardSidebar`, and the "+" is the
/// window's toolbar item (`BoardToolbar`). It renders the model and sends intents; it reads no file.
struct BoardView: View {
    @Bindable var model: BoardModel

    var body: some View {
        boardContent
        // The watch belongs to the section and to the app being active, so it runs only while the board is seen.
        .onAppear {
            model.resumeWatch()
        }
        .onDisappear {
            model.pauseWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.resumeWatch()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            model.pauseWatch()
        }
        .alert(Strings.deleteTaskTitle, isPresented: deleteIsPresented) {
            Button(Strings.deleteButton, role: .destructive) { model.confirmDelete() }
            Button(Strings.cancelButton, role: .cancel) { model.cancelDelete() }
        } message: {
            if let pending = model.pendingDeletion {
                Text(Strings.deleteTaskMessage(title: pending.title))
            }
        }
    }

    /// With no repo in the list, the board says where to add them; otherwise the columns and the footer.
    @ViewBuilder
    private var boardContent: some View {
        if model.repos.isEmpty {
            ContentUnavailableView(Strings.noRepos, systemImage: "folder", description: Text(Strings.addReposInSettings))
        } else {
            VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
                HStack(alignment: .top, spacing: DesignSystem.boardColumnSpacing) {
                    ForEach(model.columns, id: \.title) { column in
                        BoardColumnView(column: column) { action, item in
                            model.run(action, on: item)
                        }
                    }
                }
                .padding(DesignSystem.Space.lg)
                footer
            }
            // Attached to the board content, not to the window, so it does not share a view with the add sheet.
            .sheet(isPresented: startIsPresented) {
                BoardStartSheet(model: model)
            }
        }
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

    /// True while a deletion waits for confirmation. Any way of closing the alert other than "Delete" cancels.
    private var deleteIsPresented: Binding<Bool> {
        Binding(
            get: { model.pendingDeletion != nil },
            set: { if !$0 { model.cancelDelete() } }
        )
    }
}
