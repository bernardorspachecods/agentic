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
            Section {
                Button(Strings.openCodexBar) {
                    openCodexBar()
                }
            } header: {
                Text(Strings.accountsSection)
            } footer: {
                Text(Strings.accountsCaption)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.models.title)
    }

    private func openCodexBar() {
        let installed = NSWorkspace.shared.urlForApplication(withBundleIdentifier: UsageModel.codexBarBundleID)
        NSWorkspace.shared.open(installed ?? UsageModel.siteURL)
    }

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
