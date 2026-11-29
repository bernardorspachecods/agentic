import AgenticCore
import SwiftUI

/// The start options of a to-do, shared by the Start Task sheet and the Start choice of the Add To-do sheet:
/// the session (agent, model, effort and role), the other model (Independent or None, then its own agent,
/// model and effort) and the mode, with the Remote Control toggle for Claude. It yields sections for the
/// sheet's `BoardSheetForm`. The rules and the memory are in `BoardStartMemory` and the model; this view only
/// shows and changes the `values` the owner chose. No control takes focus or shows a focus ring.
struct BoardStartForm: View {
    let model: BoardModel
    @Binding var values: BoardStartValues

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
                .focusable(false)
                .focusEffectDisabled()
            }
            Section(Strings.otherSection(values.sessionRole)) {
                Picker(Strings.otherModelLabel(values.sessionRole), selection: $values.independent) {
                    Text(Strings.independentChoice).tag(true)
                    Text(Strings.noneChoice).tag(false)
                }
                .pickerStyle(.segmented)
                .focusable(false)
                .focusEffectDisabled()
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
                .focusable(false)
                .focusEffectDisabled()
                if values.session.agent == .claude {
                    Toggle(Strings.remoteControlLabel, isOn: $values.remoteControl)
                        .focusable(false)
                        .focusEffectDisabled()
                }
            }
        }
        .onChange(of: values.sessionRole) { _, role in
            // A reviewing session almost always has a separate implementer, so it starts independent.
            if role == .reviewer { values.independent = true }
        }
        .onChange(of: values.session.agent) { _, agent in
            values.session = model.startSlot(.session, agent: agent)
        }
        .onChange(of: values.other.agent) { _, agent in
            values.other = model.startSlot(.other, agent: agent)
        }
    }

    /// The labeled rows of one model: its agent, model and effort.
    @ViewBuilder
    private func slotRows(_ slot: Binding<RoleSlot>) -> some View {
        Picker(Strings.agentLabel, selection: slot.agent) {
            ForEach(TaskImplementer.allCases, id: \.self) { agent in
                Text(Strings.implementerName(agent)).tag(agent)
            }
        }
        .pickerStyle(.segmented)
        .focusable(false)
        .focusEffectDisabled()
        Picker(Strings.modelLabel, selection: slot.model) {
            ForEach(BoardStartMemory.models(for: slot.wrappedValue.agent, keeping: slot.wrappedValue.model), id: \.self) { name in
                Text(name).tag(name)
            }
        }
        .focusable(false)
        .focusEffectDisabled()
        Picker(Strings.effortLabel, selection: slot.effort) {
            ForEach(BoardStartMemory.efforts(for: slot.wrappedValue.agent), id: \.self) { effort in
                Text(effort).tag(effort)
            }
        }
        .focusable(false)
        .focusEffectDisabled()
    }
}
