import AgenticCore
import SwiftUI

/// The "Start Task" sheet: the agent (segmented), its model, effort and reviewer, opened with the
/// last values used for that agent. Start is disabled while the values are refused or a start runs,
/// and the reason is shown under the fields. The model owns the rules and the memory; the sheet only
/// holds what the owner typed.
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
            Picker(Strings.agentLabel, selection: $values.implementer) {
                ForEach(TaskImplementer.allCases, id: \.self) { implementer in
                    Text(Strings.implementerName(implementer)).tag(implementer)
                }
            }
            .pickerStyle(.segmented)
            TextField(Strings.modelLabel, text: $values.model)
            Picker(Strings.effortLabel, selection: $values.effort) {
                ForEach(BoardStartMemory.efforts(for: values.implementer), id: \.self) { effort in
                    Text(effort).tag(effort)
                }
            }
            TextField(Strings.reviewerLabel, text: $values.reviewer, prompt: Text(Strings.reviewerPlaceholder))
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
        .frame(width: DesignSystem.boardSheetWidth)
        .onAppear {
            values = model.startValues(for: model.lastStartImplementer)
        }
        .onChange(of: values.implementer) { _, implementer in
            values = model.startValues(for: implementer)
        }
    }
}
