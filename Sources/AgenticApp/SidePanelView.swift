import AgenticCore
import SwiftUI

struct SidePanelView: View {
    @Bindable var side: SidePanelModel
    @State private var expansion = RepoExpansion()

    var body: some View {
        HStack(spacing: DesignSystem.Space.none) {
            SidePanelSidebar(side: side, expansion: expansion)
            Divider()
            VStack(spacing: DesignSystem.Space.none) {
                header
                Divider()
                content
            }
        }
        .frame(width: DesignSystem.sidePanelWidth)
        .frame(maxHeight: .infinity)
        .background(DesignSystem.sidePanelBackground)
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var content: some View {
        if let url = side.selectedURL {
            TextFileView(model: side.editor(for: url), documentId: url.path, focusRequest: side.focusRequest,
                         takesMenuCommands: false,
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
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: DesignSystem.sidePanelLogoSize, height: DesignSystem.sidePanelLogoSize)
                .accessibilityHidden(true)
            Spacer()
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
        }
        .padding(DesignSystem.sidePanelHeaderPadding)
    }

    private var pinTitle: String {
        side.pinned ? Strings.sidePanelUnpin : Strings.sidePanelPin
    }
}
