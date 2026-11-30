import AgenticCore
import AppKit
import SwiftUI

/// The Shortcuts tab of the Settings window: every app shortcut with its current binding, as a grouped form.
/// Clicking a binding records the next key press. The rules are in Core; this tab shows the result and the
/// reason a binding was refused, and keeps the row recording so the owner can type another.
struct ShortcutSettingsTab: View {
    @Environment(ShortcutSettingsModel.self) private var shortcuts
    /// The row that is recording, if any.
    @State private var recording: ShortcutAction?
    /// The reason the last binding was refused, shown under its row.
    @State private var notice: ShortcutNotice?

    private static let groups: [(title: String, actions: [ShortcutAction])] = [
        (Strings.notesTitle, [.newNote, .addSelectionToBoard]),
        (Strings.formatMenu, [.bold] + ShortcutAction.headings),
        (Strings.cardMenu, [
            .cardOpenDetails, .cardStart, .cardShowWindow, .cardEnterMerge, .cardLeaveMerge, .cardDelete,
        ]),
        (Strings.viewMenu, [.showNotes, .showBoard, .expandAllRepositories, .collapseAllRepositories]),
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
            } footer: {
                Text(Strings.shortcutsCaption)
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
            notice: notice?.action == action ? notice?.text : nil,
            onRecord: { startRecording(action) },
            onKeyDown: { event in handle(event, for: action) }
        )
    }

    private func startRecording(_ action: ShortcutAction) {
        recording = action
        notice = nil
    }

    /// Escape cancels; Delete or Backspace removes the shortcut; any other key press with its modifiers is
    /// assigned, or refused with the reason beside the row.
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

/// A refused binding's reason, kept with the row it belongs to.
private struct ShortcutNotice {
    let action: ShortcutAction
    let text: String
}

/// One shortcut: its name, and a button that shows the binding (or the recording prompt). The notice of a
/// refused binding sits under it.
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
