import AppKit
import SwiftUI

/// The board window: the repository picker and the "+" on top, the four status columns below, and
/// the footer line for unreadable task files. It renders the model and sends intents; it reads no file.
struct BoardView: View {
    @Bindable var model: BoardModel

    var body: some View {
        boardContent
        .frame(minWidth: DesignSystem.boardWindowMinWidth, minHeight: DesignSystem.boardWindowMinHeight)
        // The watch belongs to the window and to the app being active, so it runs only while the board is seen.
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
        .sheet(isPresented: addIsPresented) {
            BoardAddSheet(model: model)
        }
        .alert(Strings.deleteTaskTitle, isPresented: deleteIsPresented) {
            Button(Strings.deleteButton, role: .destructive) { model.confirmDelete() }
            Button(Strings.cancelButton, role: .cancel) { model.cancelDelete() }
        } message: {
            if let pending = model.pendingDeletion {
                Text(Strings.deleteTaskMessage(title: pending.title))
            }
        }
        .alert(Strings.errorTitle, isPresented: messageIsPresented) {
            Button(Strings.okButton) { model.dismissMessage() }
        } message: {
            Text(model.message ?? "")
        }
    }

    /// With no repo in the list, the board says where to add them; otherwise the picker, the columns and the footer.
    @ViewBuilder
    private var boardContent: some View {
        if model.repos.isEmpty {
            ContentUnavailableView(Strings.noRepos, systemImage: "folder", description: Text(Strings.addReposInSettings))
        } else {
            VStack(alignment: .leading, spacing: DesignSystem.Space.none) {
                topBar
                HStack(alignment: .top, spacing: DesignSystem.boardColumnSpacing) {
                    ForEach(model.columns, id: \.title) { column in
                        BoardColumnView(column: column) { action, item in
                            model.run(action, on: item)
                        }
                    }
                }
                .padding(.horizontal, DesignSystem.Space.lg)
                footer
            }
            // Attached to the board content, not to the window, so it does not share a view with the add sheet.
            .sheet(isPresented: startIsPresented) {
                BoardStartSheet(model: model)
            }
        }
    }

    /// The repository picker ("All Repositories" or one repo) and the "+" that adds a to-do.
    private var topBar: some View {
        HStack {
            Picker(Strings.repositoryLabel, selection: repoBinding) {
                Text(Strings.allRepositories).tag(String?.none)
                ForEach(model.availableRepos) { repo in
                    Text(repo.name).tag(Optional(repo.id))
                }
            }
            .labelsHidden()
            .fixedSize()
            Spacer()
            Button(Strings.addTask, systemImage: "plus") {
                model.beginAddTask()
            }
            .labelStyle(.iconOnly)
            .help(Strings.addTask)
        }
        .padding(DesignSystem.Space.lg)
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

    private var repoBinding: Binding<String?> {
        Binding(get: { model.selectedRepoID }, set: { model.select(repo: $0) })
    }

    private var startIsPresented: Binding<Bool> {
        Binding(
            get: { model.startItem != nil },
            set: { if !$0 { model.cancelStart() } }
        )
    }

    private var addIsPresented: Binding<Bool> {
        Binding(
            get: { model.isAddPresented },
            set: { if !$0 { model.cancelAddTask() } }
        )
    }

    /// True while a deletion waits for confirmation. Any way of closing the alert other than "Delete" cancels.
    private var deleteIsPresented: Binding<Bool> {
        Binding(
            get: { model.pendingDeletion != nil },
            set: { if !$0 { model.cancelDelete() } }
        )
    }

    private var messageIsPresented: Binding<Bool> {
        Binding(
            get: { model.message != nil },
            set: { if !$0 { model.dismissMessage() } }
        )
    }
}
