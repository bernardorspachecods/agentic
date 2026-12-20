import AgenticCore
import SwiftUI

struct SidePanelView: View {
    @Bindable var side: SidePanelModel

    var body: some View {
        VStack(spacing: DesignSystem.Space.none) {
            header
            Divider()
            content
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
        } else {
            QuietEmptyState(title: Strings.sidePanelNoFiles)
                .frame(maxHeight: .infinity)
        }
    }

    private var header: some View {
        HStack(spacing: DesignSystem.Space.sm) {
            fileMenu
            Spacer()
            Button(pinTitle, systemImage: side.pinned ? "pin.fill" : "pin") {
                side.pinned.toggle()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help(pinTitle)
        }
        .padding(DesignSystem.sidePanelHeaderPadding)
    }

    private var fileMenu: some View {
        let urls = side.files
        let titles = SidePanelFiles.menuTitles(for: urls)
        return Menu {
            ForEach(urls.indices, id: \.self) { index in
                Button(titles[index]) { side.select(urls[index]) }
            }
        } label: {
            Text(selectedTitle(urls: urls, titles: titles))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private func selectedTitle(urls: [URL], titles: [String]) -> String {
        guard let selected = side.selectedURL, let index = urls.firstIndex(of: selected) else {
            return Strings.sidePanelNoFiles
        }
        return titles[index]
    }

    private var pinTitle: String {
        side.pinned ? Strings.sidePanelUnpin : Strings.sidePanelPin
    }
}
