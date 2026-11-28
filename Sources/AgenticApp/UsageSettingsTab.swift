import AgenticCore
import AppKit
import SwiftUI

/// The Usage tab of the Settings window, as a grouped form: which providers the menu bar panel shows,
/// and the Codex sign-in. Its values and actions are `UsageModel`'s; the model saves them.
struct UsageSettingsTab: View {
    @Environment(UsageModel.self) private var usage

    var body: some View {
        Form {
            Section {
                ForEach([UsageProvider.claude, .codex], id: \.self) { provider in
                    Toggle(Strings.providerName(provider), isOn: shownBinding(provider))
                        .disabled(!usage.visibility.canChange(provider))
                }
            } header: {
                Text(Strings.usagePanelSection)
            } footer: {
                Text(Strings.usagePanelCaption)
            }
            Section {
                HStack {
                    Button(Strings.codexSignIn) {
                        usage.signInToCodex()
                    }
                    Button(Strings.openCodexBar) {
                        NSWorkspace.shared.open(UsageSettingsTab.codexBarApp)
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
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.usage.title)
    }

    static let codexBarApp = URL(fileURLWithPath: "/Applications/CodexBar.app")

    private func shownBinding(_ provider: UsageProvider) -> Binding<Bool> {
        Binding(
            get: { usage.visibility.shows(provider) },
            set: { usage.setShown(provider, $0) }
        )
    }
}
