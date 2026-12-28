import AgenticCore
import SwiftUI

struct SidePanelView: View {
    @Bindable var side: SidePanelModel
    @State private var expansion = RepoExpansion()

    var body: some View {
        HStack(spacing: DesignSystem.Space.none) {
            if !side.isSidebarHidden {
                SidePanelSidebar(side: side, expansion: expansion)
                Divider()
            }
            VStack(spacing: DesignSystem.Space.none) {
                header
                Divider()
                content
            }
        }
        .frame(width: DesignSystem.sidePanelWidth(sidebarHidden: side.isSidebarHidden))
        .frame(maxHeight: .infinity)
        .background(DesignSystem.sidePanelBackground)
        .ignoresSafeArea()
        .alert(Strings.deleteNoteTitle, isPresented: deleteIsPresented) {
            Button(Strings.deleteButton, role: .destructive) { side.confirmDeleteNote() }
            Button(Strings.cancelButton, role: .cancel) { side.cancelDeleteNote() }
        } message: {
            if let pending = side.pendingNoteDeletion {
                Text(Strings.deleteNoteMessage(note: pending.key.noteID, repo: pending.repo))
            }
        }
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { side.panelErrorMessage = nil }
        } message: {
            Text(side.panelErrorMessage ?? "")
        }
    }

    private var deleteIsPresented: Binding<Bool> {
        Binding(
            get: { side.pendingNoteDeletion != nil },
            set: { if !$0 { side.cancelDeleteNote() } }
        )
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { side.panelErrorMessage != nil },
            set: { if !$0 { side.panelErrorMessage = nil } }
        )
    }

    @ViewBuilder
    private var content: some View {
        if let url = side.selectedURL {
            TextFileView(model: side.editor(for: url), documentId: url.path, focusRequest: side.focusRequest,
                         focusesOnAppear: !side.browsingByKeyboard,
                         onSelectionAction: { side.addSelection(in: url, choice: $0, text: $1, range: $2) })
                .id(url)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            QuietEmptyState(title: Strings.sidePanelNoFiles)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var header: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            Button(sidebarTitle, systemImage: "sidebar.left") {
                toggleSidebar()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help(sidebarTitle)
            Button(Strings.newNote, systemImage: "plus") {
                side.beginNewNote()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help(Strings.newNote)
            Button(pinTitle, systemImage: side.pinned ? "pin.fill" : "pin") {
                side.pinned.toggle()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help(pinTitle)
            Spacer()
            MenuBarIcon.glyph(holding: false, lidClosed: false)
                .resizable()
                .frame(width: DesignSystem.sidePanelLogoSize, height: DesignSystem.sidePanelLogoSize)
                .foregroundStyle(DesignSystem.sidePanelLogoColor)
                .accessibilityHidden(true)
        }
        .padding(DesignSystem.sidePanelHeaderPadding)
    }

    private var sidebarTitle: String {
        side.isSidebarHidden ? Strings.sidePanelShowSidebar : Strings.sidePanelHideSidebar
    }

    private func toggleSidebar() {
        side.isSidebarHidden.toggle()
        if side.isSidebarHidden {
            side.focusRequest += 1
        }
    }

    private var pinTitle: String {
        side.pinned ? Strings.sidePanelUnpin : Strings.sidePanelPin
    }
}
