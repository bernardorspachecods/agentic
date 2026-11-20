import AgenticCore
import SwiftUI

/// The "Start Task" sheet: the mode, the implementer's agent, model and effort, and the reviewer, opened
/// with the last values used for that agent. Every row has its label. Start is disabled while the values
/// are refused or a start runs, and the reason is shown under the fields. The model owns the rules and the
/// memory; the sheet only holds what the owner chose.
struct BoardStartSheet: View {
    @Bindable var model: BoardModel
    @State private var values = BoardStartValues(implementer: .claude, model: "", effort: "", reviewer: "")

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
            Text(Strings.startTaskTitle)
                .textRole(.subtitle)
            if let title = model.startTitle {
                Text(title)
                    .textRole(.captionSecondary)
            }
            LabeledContent(Strings.modeLabel) {
                Picker(Strings.modeLabel, selection: $values.mode) {
                    ForEach(TaskMode.allCases, id: \.self) { mode in
                        Text(Strings.modeName(mode)).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            group(Strings.implementerSection) {
                LabeledContent(Strings.agentLabel) {
                    Picker(Strings.agentLabel, selection: $values.implementer) {
                        ForEach(TaskImplementer.allCases, id: \.self) { implementer in
                            Text(Strings.implementerName(implementer)).tag(implementer)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                LabeledContent(Strings.modelLabel) {
                    Picker(Strings.modelLabel, selection: $values.model) {
                        ForEach(BoardStartMemory.models(for: values.implementer, keeping: values.model), id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    .labelsHidden()
                }
                LabeledContent(Strings.effortLabel) {
                    Picker(Strings.effortLabel, selection: $values.effort) {
                        ForEach(BoardStartMemory.efforts(for: values.implementer), id: \.self) { effort in
                            Text(effort).tag(effort)
                        }
                    }
                    .labelsHidden()
                }
            }
            group(Strings.reviewerSection) {
                LabeledContent(Strings.reviewerLabel) {
                    Picker(Strings.reviewerLabel, selection: $values.reviewer) {
                        ForEach(BoardStartMemory.reviewers(keeping: values.reviewer), id: \.self) { reviewer in
                            Text(BoardStartMemory.reviewerName(reviewer)).tag(reviewer)
                        }
                    }
                    .labelsHidden()
                }
            }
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
                .keyboardShortcut(.defaultAction)
                .disabled(model.isStarting || model.startProblem(values) != nil)
            }
        }
        .padding(DesignSystem.Space.lg)
        .frame(width: DesignSystem.sheetWidth)
        .onAppear {
            values = model.startValues(for: model.lastStartImplementer)
        }
        .onChange(of: values.implementer) { _, implementer in
            let mode = values.mode
            values = model.startValues(for: implementer)
            values.mode = mode
        }
    }

    /// A titled group of labeled rows.
    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            Text(title)
                .textRole(.groupTitle)
            content()
        }
    }
}
