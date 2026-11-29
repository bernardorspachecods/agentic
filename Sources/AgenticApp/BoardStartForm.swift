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
    /// The agents turned on in Settings, saved under the same keys as the usage panel's choice. An open sheet follows a change at once.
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
        .onChange(of: visibility) { _, shown in
            values = BoardStartMemory.corrected(values, for: shown)
        }
    }

    /// The labeled rows of one model: its agent, model and effort. The agent row is offered only when more than
    /// one agent is on; with one, the model and effort still show.
    @ViewBuilder
    private func slotRows(_ slot: Binding<RoleSlot>) -> some View {
        if visibility.implementers.count > 1 {
            Picker(Strings.agentLabel, selection: slot.agent) {
                ForEach(visibility.implementers, id: \.self) { agent in
                    Text(Strings.implementerName(agent)).tag(agent)
                }
            }
            .pickerStyle(.segmented)
            .focusable(false)
            .focusEffectDisabled()
        }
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
