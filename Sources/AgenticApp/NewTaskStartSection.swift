import AgenticCore
import SwiftUI

struct NewTaskStartSection: View {
    let model: NewTaskModel
    @Binding var values: NewTaskStartValues
    @AppStorage(SettingsKeys.usageShowsClaude) private var storedClaude: Bool?
    @AppStorage(SettingsKeys.usageShowsCodex) private var storedCodex: Bool?

    private var visibility: UsageVisibility {
        UsageVisibility(storedClaude: storedClaude, storedCodex: storedCodex)
    }

    var body: some View {
        Group {
            Section(Strings.sessionSection) {
                slotRows($values.session)
            }
            Section {
                Picker(Strings.modeLabel, selection: $values.mode) {
                    ForEach(TaskMode.allCases, id: \.self) { mode in
                        Text(Strings.modeName(mode)).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                if values.session.agent == .claude {
                    Toggle(Strings.remoteControlLabel, isOn: $values.remoteControl)
                }
            }
        }
        .onChange(of: values.session.agent) { _, agent in
            values.session = model.startSlot(.session, agent: agent)
        }
        .onChange(of: visibility) { _, shown in
            values = NewTaskMemory.corrected(values, for: shown)
        }
    }

    @ViewBuilder
    private func slotRows(_ slot: Binding<RoleSlot>) -> some View {
        if visibility.implementers.count > 1 {
            Picker(Strings.agentLabel, selection: slot.agent) {
                ForEach(visibility.implementers, id: \.self) { agent in
                    Text(Strings.implementerName(agent)).tag(agent)
                }
            }
            .pickerStyle(.segmented)
        }
        NewTaskModelPicker(agent: slot.wrappedValue.agent, model: slot.model)
        Picker(Strings.effortLabel, selection: slot.effort) {
            ForEach(NewTaskMemory.efforts(for: slot.wrappedValue.agent), id: \.self) { effort in
                Text(effort).tag(effort)
            }
        }
    }
}

struct NewTaskModelPicker: View {
    let agent: TaskImplementer
    @Binding var model: String

    var body: some View {
        Picker(Strings.modelLabel, selection: $model) {
            ForEach(NewTaskMemory.models(for: agent, keeping: model), id: \.self) { name in
                Text(name).tag(name)
            }
        }
    }
}
