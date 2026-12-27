import AgenticCore
import SwiftUI

struct DevlabSettingsTab: View {
    @Environment(DevlabLightsModel.self) private var lights

    var body: some View {
        Form {
            Section {
                DevlabLightsToggle(title: Strings.devlabLightsToggle, lights: lights)
            } footer: {
                if let failure = lights.failure {
                    Text(Strings.devlabFailure(failure))
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.devlab.title)
        .onAppear { lights.refresh() }
    }
}

struct DevlabLightsToggle: View {
    let title: String
    let lights: DevlabLightsModel

    var body: some View {
        Toggle(title, isOn: Binding(
            get: { lights.state?.looksOn ?? false },
            set: { lights.setOn($0) }
        ))
        .disabled(lights.isBusy || lights.state == nil)
    }
}
