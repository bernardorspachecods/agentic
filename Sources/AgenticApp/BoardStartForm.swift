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
            }
            Section(Strings.implementationSection) {
                Picker(Strings.implementerLabel, selection: $values.independent) {
                    Text(Strings.thisSessionChoice).tag(false)
                    Text(Strings.independentChoice).tag(true)
                }
                .pickerStyle(.segmented)
                if values.independent {
                    slotRows($values.implementer)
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
        .onChange(of: values.session.agent) { _, agent in
            values.session = model.startSlot(.session, agent: agent)
        }
        .onChange(of: values.implementer.agent) { _, agent in
            values.implementer = model.startSlot(.implementer, agent: agent)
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
