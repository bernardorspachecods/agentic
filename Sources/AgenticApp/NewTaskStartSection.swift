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
        Picker(Strings.modelLabel, selection: slot.model) {
            ForEach(NewTaskMemory.models(for: slot.wrappedValue.agent, keeping: slot.wrappedValue.model), id: \.self) { name in
                Text(name).tag(name)
            }
        }
        Picker(Strings.effortLabel, selection: slot.effort) {
            ForEach(NewTaskMemory.efforts(for: slot.wrappedValue.agent), id: \.self) { effort in
                Text(effort).tag(effort)
            }
        }
    }
}

struct NewTaskModeSection: View {
    @Binding var mode: TaskMode
    let hasDescription: Bool

    var body: some View {
        Section {
            Picker(Strings.modeLabel, selection: $mode) {
                ForEach(TaskMode.allCases, id: \.self) { mode in
                    Text(Strings.modeName(mode)).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .disabled(!hasDescription)
        }
    }
}
