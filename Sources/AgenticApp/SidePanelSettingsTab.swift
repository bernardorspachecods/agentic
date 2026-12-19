import AgenticCore
import SwiftUI
import UniformTypeIdentifiers

struct SidePanelSettingsTab: View {
    @Environment(SidePanelModel.self) private var side
    @State private var isImporting = false

    private static let fileTypes: [UTType] = [.plainText] + ["md", "markdown"].compactMap { UTType(filenameExtension: $0) }

    var body: some View {
        let model = Bindable(side)
        let urls = side.files
        let titles = SidePanelFiles.menuTitles(for: urls)
        Form {
            Section {
                Toggle(Strings.sidePanelEnable, isOn: model.isEnabled)
            }
            Section {
                ForEach(urls.indices, id: \.self) { index in
                    HStack {
                        Text(titles[index])
                            .lineLimit(1)
                        Spacer()
                        if side.canRemove(urls[index]) {
                            Button(Strings.sidePanelRemoveFile, systemImage: "minus.circle") {
                                side.remove(urls[index])
                            }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                        }
                    }
                }
                Button(Strings.sidePanelAddFile, systemImage: "plus") {
                    isImporting = true
                }
            } header: {
                Text(Strings.sidePanelFiles)
            }
        }
        .formStyle(.grouped)
        .navigationTitle(SettingsTab.sidePanel.title)
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: Self.fileTypes,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let picked):
                if let url = picked.first { side.add(url) }
            case .failure(let error):
                if !FolderPicker.isCancel(error) {
                    side.errorMessage = Strings.sidePanelAddFailed(error.localizedDescription)
                }
            }
        }
        .alert(Strings.errorTitle, isPresented: errorIsPresented) {
            Button(Strings.okButton) { side.errorMessage = nil }
        } message: {
            Text(side.errorMessage ?? "")
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { side.errorMessage != nil },
            set: { if !$0 { side.errorMessage = nil } }
        )
    }
}
