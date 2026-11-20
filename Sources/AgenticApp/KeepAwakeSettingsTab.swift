import AgenticCore
import SwiftUI

/// The Keep Awake tab of the Settings window, as a grouped form: first the mode (when the Mac is kept
/// awake), then the scope of the hold. Its values are the model's; the model saves them.
struct KeepAwakeSettingsTab: View {
    @Environment(KeepAwakeModel.self) private var keepAwake

    var body: some View {
        let model = Bindable(keepAwake)
        Form {
            Section {
                Picker(Strings.keepAwakeModeSection, selection: model.mode) {
                    Text(Strings.keepAwakeNever).tag(KeepAwakeMode.never)
                    Text(Strings.keepAwakeAlways).tag(KeepAwakeMode.always)
                    Text(Strings.keepAwakeWhileWorking).tag(KeepAwakeMode.whileWorking)
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()
            } header: {
                Text(Strings.keepAwakeModeSection)
            } footer: {
                VStack(alignment: .leading) {
                    Text(Strings.keepAwakeWhileWorkingCaption(seconds: KeepAwakeModel.pollSeconds))
                    if keepAwake.holdFailed {
                        Text(Strings.keepAwakeFailed)
                    }
                }
            }
            Section {
                Picker(Strings.keepAwakeScopeLabel, selection: model.scope) {
                    Text(Strings.keepAwakeScopeMacOnly).tag(KeepAwakeScope.macOnly)
                    Text(Strings.keepAwakeScopeMacAndDisplay).tag(KeepAwakeScope.macAndDisplay)
                }
            } header: {
                Text(Strings.scopeSection)
            } footer: {
                Text(Strings.keepAwakeScopeCaption)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.keepAwake.title)
    }
}
