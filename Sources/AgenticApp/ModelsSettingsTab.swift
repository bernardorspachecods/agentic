import AgenticCore
import AppKit
import SwiftUI

struct ModelsSettingsTab: View {
    @Environment(UsageModel.self) private var usage

    var body: some View {
        Form {
            Section {
                ForEach(TaskImplementer.allCases, id: \.self) { agent in
                    toggle(Strings.implementerName(agent), agent.usageProvider)
                }
                toggle(Strings.antigravityName, .antigravity)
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

    private func toggle(_ name: String, _ provider: UsageProvider) -> some View {
        Toggle(isOn: Binding(
            get: { usage.visibility.shows(provider) },
            set: { usage.setShown(provider, $0) }
        )) {
            Text(name)
            if usage.visibility.shows(provider), let failure = usage.reading(for: provider).failure {
                Text(UsageMessages.reason(for: failure))
            }
        }
        .disabled(!usage.visibility.canChange(provider))
    }
}
