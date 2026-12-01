import AgenticCore
import SwiftUI

struct BoardStartForm: View {
    let model: BoardModel
    @Binding var values: BoardStartValues
    @AppStorage(SettingsKeys.usageShowsClaude) private var storedClaude: Bool?
    @AppStorage(SettingsKeys.usageShowsCodex) private var storedCodex: Bool?

    private var visibility: UsageVisibility {
        UsageVisibility(storedClaude: storedClaude, storedCodex: storedCodex)
    }

    var body: some View {
        Group {
            Section(Strings.sessionSection) {
                slotRows($values.session)
                Picker(Strings.sessionRoleLabel, selection: $values.sessionRole) {
                    ForEach(SessionRole.allCases, id: \.self) { role in
                        Text(Strings.roleName(role)).tag(role)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section(Strings.otherSection(values.sessionRole)) {
                Picker(Strings.otherModelLabel(values.sessionRole), selection: $values.independent) {
                    Text(Strings.independentChoice).tag(true)
                    Text(Strings.noneChoice).tag(false)
                }
                .pickerStyle(.segmented)
                if values.independent {
                    slotRows($values.other)
                }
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
        .onChange(of: values.sessionRole) { _, role in
            if role == .reviewer { values.independent = true }
        }
        .onChange(of: values.session.agent) { _, agent in
            values.session = model.startSlot(.session, agent: agent)
        }
        .onChange(of: values.other.agent) { _, agent in
            values.other = model.startSlot(.other, agent: agent)
        }
        .onChange(of: visibility) { _, shown in
            values = BoardStartMemory.corrected(values, for: shown)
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
            ForEach(BoardStartMemory.models(for: slot.wrappedValue.agent, keeping: slot.wrappedValue.model), id: \.self) { name in
                Text(name).tag(name)
            }
        }
        Picker(Strings.effortLabel, selection: slot.effort) {
            ForEach(BoardStartMemory.efforts(for: slot.wrappedValue.agent), id: \.self) { effort in
                Text(effort).tag(effort)
            }
        }
    }
}
