import AgenticCore
import AppKit
import SwiftUI

struct ShortcutSettingsTab: View {
    @Environment(ShortcutSettingsModel.self) private var shortcuts
    @Environment(SidePanelModel.self) private var side
    @State private var recording: ShortcutAction?
    @State private var notice: ShortcutNotice?

    private static let groups: [(title: String, actions: [ShortcutAction])] = [
        (Strings.notesTitle, [.newNote, .addSelectionToBoard]),
        (Strings.formatMenu, [.bold] + ShortcutAction.headings),
        (Strings.cardMenu, [.cardOpenDetails, .cardStart]),
        (Strings.viewMenu, [.showNotes, .showBoard, .expandAllRepositories, .collapseAllRepositories]),
        (Strings.sidePanelTab, [.toggleSidePanel]),
    ]

    var body: some View {
        Form {
            ForEach(Self.groups, id: \.title) { group in
                Section {
                    ForEach(group.actions, id: \.self) { action in
                        row(for: action)
                    }
                } header: {
                    Text(group.title)
                }
            }
            Section {
                Button(Strings.restoreDefaults) {
                    shortcuts.restoreDefaults()
                    recording = nil
                    notice = nil
                }
            }
        }
        .formStyle(.grouped)
        .frame(height: DesignSystem.settingsShortcutListHeight)
        .navigationTitle(SettingsTab.shortcuts.title)
    }

    private func row(for action: ShortcutAction) -> some View {
        ShortcutRow(
            title: action.title,
            binding: shortcuts.binding(for: action),
            isRecording: recording == action,
            notice: notice?.action == action ? notice?.text : failure(of: action),
            onRecord: { startRecording(action) },
            onKeyDown: { event in handle(event, for: action) }
        )
    }

    private func failure(of action: ShortcutAction) -> String? {
        action == .toggleSidePanel && side.hotKeyFailed ? Strings.shortcutNotRegistered : nil
    }

    private func startRecording(_ action: ShortcutAction) {
        recording = action
        notice = nil
    }

    private func handle(_ event: NSEvent, for action: ShortcutAction) {
        switch event.keyCode {
        case ShortcutKeyCode.escape:
            recording = nil
            notice = nil
        case ShortcutKeyCode.delete, ShortcutKeyCode.forwardDelete:
            apply(nil, to: action)
        default:
            if let binding = ShortcutBinding.from(event) {
                apply(binding, to: action)
            }
        }
    }

    private func apply(_ binding: ShortcutBinding?, to action: ShortcutAction) {
        switch shortcuts.assign(binding, to: action) {
        case .applied:
            recording = nil
            notice = nil
        case .refused(let refusal):
            notice = ShortcutNotice(action: action, text: refusal.message)
        case .conflict(let other):
            notice = ShortcutNotice(action: action, text: Strings.shortcutInUse(other.title))
        }
    }
}

private struct ShortcutNotice {
    let action: ShortcutAction
    let text: String
}

private struct ShortcutRow: View {
    let title: String
    let binding: ShortcutBinding?
    let isRecording: Bool
    let notice: String?
    let onRecord: () -> Void
    let onKeyDown: @MainActor (NSEvent) -> Void

    var body: some View {
        VStack(alignment: .leading) {
            LabeledContent(title) {
                Button(label, action: onRecord)
                    .buttonStyle(.bordered)
            }
            if let notice {
                Text(notice)
                    .textRole(.captionSecondary)
            }
        }
        .modifier(ShortcutRecording(isActive: isRecording, onKeyDown: onKeyDown))
    }

    private var label: String {
        if isRecording {
            return Strings.typeShortcut
        }
        return binding?.display ?? Strings.noShortcut
    }
}
