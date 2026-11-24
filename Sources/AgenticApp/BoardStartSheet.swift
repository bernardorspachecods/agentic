import AgenticCore
import SwiftUI

/// The "Start Task" sheet: the task being started, then the session (its agent, model, effort and role),
/// the other model of the pair (independent or none), and the mode. Start is disabled while the values are
/// refused or a start runs, and the reason is shown above the buttons. The model owns the rules and the
/// memory; the sheet only holds what the owner chose. No control takes focus or shows a focus ring when the sheet opens.
struct BoardStartSheet: View {
    @Bindable var model: BoardModel
    @State private var values = BoardStartMemory.values()

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
                Text(Strings.startTaskTitle)
                    .textRole(.captionSecondary)
                if let title = model.startTitle {
                    Text(title)
                        .textRole(.sheetTitle)
                }
            }
            Form {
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
            .formStyle(.grouped)
            .focusEffectDisabled()
            if let problem = model.startProblem(values) {
                Text(problem)
                    .textRole(.captionSecondary)
            }
            HStack {
                Spacer()
                Button(Strings.cancelButton, role: .cancel) {
                    model.cancelStart()
                }
                .keyboardShortcut(.cancelAction)
                .disabled(model.isStarting)
                Button(Strings.startButton) {
                    model.start(values)
                }
                .sheetPrimaryButton(isEnabled: !model.isStarting && model.startProblem(values) == nil)
            }
        }
        .padding(DesignSystem.Space.lg)
        .frame(width: DesignSystem.startSheetWidth)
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
