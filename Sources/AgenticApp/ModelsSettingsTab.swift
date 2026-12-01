import AgenticCore
import AppKit
import SwiftUI

struct ModelsSettingsTab: View {
    @Environment(UsageModel.self) private var usage

    var body: some View {
        Form {
            Section {
                ForEach(TaskImplementer.allCases, id: \.self) { agent in
                    Toggle(Strings.implementerName(agent), isOn: shownBinding(agent))
                        .disabled(!usage.visibility.canChange(agent.usageProvider))
                }
            } header: {
                Text(Strings.agentsSection)
            } footer: {
                Text(Strings.agentsCaption)
            }
            if usage.visibility.shows(TaskImplementer.codex) {
                Section {
                    HStack {
                        Button(Strings.codexSignIn) {
                            usage.signInToCodex()
                        }
                        Button(Strings.openCodexBar) {
                            NSWorkspace.shared.open(ModelsSettingsTab.codexBarApp)
                        }
                    }
                } header: {
                    Text(Strings.codexSignInSection)
                } footer: {
                    VStack(alignment: .leading) {
                        Text(Strings.codexSignInCaption)
                        if let error = usage.codexSignInError {
                            Text(error)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.models.title)
    }

    static let codexBarApp = URL(fileURLWithPath: "/Applications/CodexBar.app")

    private func shownBinding(_ agent: TaskImplementer) -> Binding<Bool> {
        Binding(
            get: { usage.visibility.shows(agent) },
            set: { usage.setShown(agent.usageProvider, $0) }
        )
    }
}
