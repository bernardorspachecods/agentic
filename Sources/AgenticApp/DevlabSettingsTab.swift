import AgenticCore
import SwiftUI

struct DevlabSettingsTab: View {
    @Environment(DevlabLightsModel.self) private var lights

    var body: some View {
        Form {
            Section {
                Toggle(Strings.devlabLightsToggle, isOn: Binding(
                    get: { lights.state?.looksOn ?? false },
                    set: { lights.setOn($0) }
                ))
                .disabled(lights.isBusy || lights.state == nil)
            } footer: {
                if let failure = lights.failure {
                    Text(Self.text(failure))
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.devlab.title)
        .onAppear { lights.refresh() }
    }

    private static func text(_ failure: DevlabLightsError) -> String {
        switch failure {
        case .homelabNotFound: Strings.devlabHomelabNotFound
        case .noAnswer: Strings.devlabNoAnswer
        case .failed: Strings.devlabLightsFailed
        }
    }
}
