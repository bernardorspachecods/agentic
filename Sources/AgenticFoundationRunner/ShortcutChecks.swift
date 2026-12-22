import AgenticCore

private func removed(from settings: inout ShortcutSettings, _ action: ShortcutAction) -> ShortcutBinding? {
    _ = settings.assign(nil, to: action)
    return settings.binding(for: action)
}

func shortcutChecks() -> [Outcome] {
    let command = ShortcutBinding(key: "n", modifiers: .command)
    let shiftCommandT = ShortcutBinding(key: "t", modifiers: [.command, .shift])
    var outcomes: [Outcome] = []

    outcomes += [
        expectEqual("shortcut display: Command N", command.display, "⌘N"),
        expectEqual("shortcut display: Shift Command T", shiftCommandT.display, "⇧⌘T"),
        expectEqual("shortcut display: all four modifiers in order",
                    ShortcutBinding(key: "k", modifiers: [.command, .shift, .option, .control]).display, "⌃⌥⇧⌘K"),
        expectEqual("shortcut display: a digit key", ShortcutBinding(key: "1", modifiers: .command).display, "⌘1"),
        expectEqual("shortcut display: a key typed uppercase is stored lowercase",
                    ShortcutBinding(key: "T", modifiers: .command), ShortcutBinding(key: "t", modifiers: .command)),
    ]

    outcomes += [
        expectEqual("shortcut rule: Command is enough", command.refusal, nil),
        expectEqual("shortcut rule: Control is enough",
                    ShortcutBinding(key: "k", modifiers: .control).refusal, nil),
        expectEqual("shortcut rule: a plain key is refused",
                    ShortcutBinding(key: "t", modifiers: []).refusal, .needsCommandOrControl),
        expectEqual("shortcut rule: Option and Shift alone are refused",
                    ShortcutBinding(key: "t", modifiers: [.option, .shift]).refusal, .needsCommandOrControl),
        expectEqual("shortcut rule: a space is an unsupported key",
                    ShortcutBinding(key: " ", modifiers: .command).refusal, .unsupportedKey),
    ]

    let reservedKeys: [(Character, ShortcutModifiers)] = [
        ("q", .command), ("w", .command), ("h", .command), ("m", .command), (",", .command),
        ("c", .command), ("v", .command), ("x", .command), ("a", .command), ("z", .command),
        ("z", [.command, .shift]),
    ]
    for (key, modifiers) in reservedKeys {
        outcomes.append(expectEqual(
            "shortcut reserved: \(ShortcutBinding(key: key, modifiers: modifiers).display) is refused",
            ShortcutBinding(key: key, modifiers: modifiers).refusal, .reserved
        ))
    }
    outcomes += [
        expectEqual("shortcut reserved: Shift Command Q is allowed",
                    ShortcutBinding(key: "q", modifiers: [.command, .shift]).refusal, nil),
        expectEqual("shortcut reserved: no default is reserved",
                    ShortcutAction.allCases.compactMap(\.defaultBinding).filter { $0.refusal != nil }.count, 0),
    ]

    outcomes += [
        expectEqual("shortcut default: New Note", ShortcutAction.newNote.defaultBinding, command),
        expectEqual("shortcut default: New To-do from Selection",
                    ShortcutAction.addSelectionToBoard.defaultBinding, shiftCommandT),
        expectEqual("shortcut default: Bold", ShortcutAction.bold.defaultBinding,
                    ShortcutBinding(key: "b", modifiers: .command)),
        expectEqual("shortcut default: Notes is Command 1", ShortcutAction.showNotes.defaultBinding,
                    ShortcutBinding(key: "1", modifiers: .command)),
        expectEqual("shortcut default: Board is Command 2", ShortcutAction.showBoard.defaultBinding,
                    ShortcutBinding(key: "2", modifiers: .command)),
        expectEqual("shortcut default: the side panel is Control Option N",
                    ShortcutAction.toggleSidePanel.defaultBinding,
                    ShortcutBinding(key: "n", modifiers: [.control, .option])),
        expectEqual("shortcut default: Heading 1 has none", ShortcutAction.heading1.defaultBinding, nil),
        expectEqual("shortcut default: Heading 2 has none", ShortcutAction.heading2.defaultBinding, nil),
        expectEqual("shortcut default: Heading 3 has none", ShortcutAction.heading3.defaultBinding, nil),
        expectEqual("shortcut default: no two defaults conflict",
                    ShortcutAction.allCases.filter { action in
                        guard let binding = action.defaultBinding else { return false }
                        return ShortcutSettings().conflict(for: action, binding: binding) != nil
                    }.count, 0),
    ]

    for action in ShortcutAction.allCases {
        guard let binding = action.defaultBinding else { continue }
        outcomes.append(expectEqual(
            "shortcut parse: \(action.rawValue) round trips",
            ShortcutBinding(parsing: binding.display), binding
        ))
    }
    outcomes += [
        expectEqual("shortcut parse: all modifiers round trip",
                    ShortcutBinding(parsing: "⌃⌥⇧⌘K"),
                    ShortcutBinding(key: "k", modifiers: [.command, .shift, .option, .control])),
        expectEqual("shortcut parse: symbols in another order are read",
                    ShortcutBinding(parsing: "⌘⇧t"), shiftCommandT),
        expectEqual("shortcut parse: empty text is nil", ShortcutBinding(parsing: "")?.display, nil),
        expectEqual("shortcut parse: a modifier alone is nil", ShortcutBinding(parsing: "⌘")?.display, nil),
        expectEqual("shortcut parse: two keys are nil", ShortcutBinding(parsing: "⌘TT")?.display, nil),
        expectEqual("shortcut parse: a repeated modifier is nil", ShortcutBinding(parsing: "⌘⌘T")?.display, nil),
        expectEqual("shortcut parse: a key without Command or Control is nil",
                    ShortcutBinding(parsing: "⇧T")?.display, nil),
        expectEqual("shortcut parse: a reserved binding is nil", ShortcutBinding(parsing: "⌘Q")?.display, nil),
        expectEqual("shortcut parse: none is not a binding", ShortcutBinding(parsing: "none")?.display, nil),
    ]

    return outcomes
}

func keyCodeLookupChecks() -> [Outcome] {
    let layout: (UInt16, Bool) -> Character? = { code, shift in
        switch (code, shift) {
        case (45, false): "n"
        case (45, true): "N"
        case (18, false): "1"
        case (18, true): "!"
        default: nil
        }
    }
    return [
        expectEqual("key code: a letter", KeyCodeLookup.keyCode(for: "n", translate: layout), 45),
        expectEqual("key code: a digit", KeyCodeLookup.keyCode(for: "1", translate: layout), 18),
        expectEqual("key code: a character typed with Shift", KeyCodeLookup.keyCode(for: "!", translate: layout), 18),
        expectEqual("key code: a character the layout lacks", KeyCodeLookup.keyCode(for: "ç", translate: layout), nil),
    ]
}

func shortcutAssignChecks() -> [Outcome] {
    let command = ShortcutBinding(key: "n", modifiers: .command)
    var outcomes: [Outcome] = []
    var settings = ShortcutSettings()
    outcomes += [
        expectEqual("shortcut assign: a free binding is applied",
                    settings.assign(ShortcutBinding(key: "j", modifiers: .command), to: .bold), .applied),
        expectEqual("shortcut assign: the new binding is in effect",
                    settings.binding(for: .bold), ShortcutBinding(key: "j", modifiers: .command)),
        expectEqual("shortcut assign: a conflict names the other action",
                    settings.assign(command, to: .bold), .conflict(.newNote)),
        expectEqual("shortcut assign: a conflict changes nothing",
                    settings.binding(for: .bold), ShortcutBinding(key: "j", modifiers: .command)),
        expectEqual("shortcut assign: a refused binding names its reason",
                    settings.assign(ShortcutBinding(key: "k", modifiers: []), to: .bold), .refused(.needsCommandOrControl)),
        expectEqual("shortcut assign: an action keeps its own binding",
                    settings.assign(ShortcutBinding(key: "j", modifiers: .command), to: .bold), .applied),
        expectEqual("shortcut assign: none removes the shortcut",
                    removed(from: &settings, .bold), nil),
    ]

    var resolved = ShortcutSettings()
    outcomes.append(expectEqual("shortcut resolve: no override gives the default",
                                resolved.binding(for: .showBoard), ShortcutBinding(key: "2", modifiers: .command)))
    _ = resolved.assign(ShortcutBinding(key: "k", modifiers: [.control, .option]), to: .showBoard)
    outcomes.append(expectEqual("shortcut resolve: an override replaces the default",
                                resolved.binding(for: .showBoard),
                                ShortcutBinding(key: "k", modifiers: [.control, .option])))
    _ = resolved.assign(nil, to: .showBoard)
    outcomes.append(expectEqual("shortcut resolve: a none override removes the default",
                                resolved.binding(for: .showBoard), nil))
    resolved.restoreDefaults()
    outcomes.append(expectEqual("shortcut resolve: restore brings the default back",
                                resolved.binding(for: .showBoard), ShortcutBinding(key: "2", modifiers: .command)))
    outcomes.append(expectEqual("shortcut resolve: restore keeps no overrides",
                                resolved.overrides.count, 0))

    return outcomes
}

func shortcutStoredChecks() -> [Outcome] {
    let command = ShortcutBinding(key: "n", modifiers: .command)
    var outcomes: [Outcome] = []
    var changed = ShortcutSettings()
    _ = changed.assign(ShortcutBinding(key: "j", modifiers: [.command, .shift]), to: .bold)
    _ = changed.assign(nil, to: .heading1)
    outcomes += [
        expectEqual("shortcut stored: a round trip keeps the overrides",
                    ShortcutSettings(stored: changed.stored), changed),
        expectEqual("shortcut stored: an untouched action has no entry", changed.stored["newNote"], nil),
        expectEqual("shortcut stored: a removed shortcut is stored as none",
                    changed.stored[ShortcutAction.heading1.rawValue], ShortcutSettings.noneText),
        expectEqual("shortcut stored: an unknown id is ignored",
                    ShortcutSettings(stored: ["noSuchAction": "⌘Z"]), ShortcutSettings()),
        expectEqual("shortcut stored: invalid text falls back to the default",
                    ShortcutSettings(stored: ["newNote": "not a shortcut"]).binding(for: .newNote), command),
        expectEqual("shortcut stored: a reserved stored binding falls back to the default",
                    ShortcutSettings(stored: ["newNote": "⌘Q"]).binding(for: .newNote), command),
        expectEqual("shortcut stored: none in storage removes the shortcut",
                    ShortcutSettings(stored: ["bold": ShortcutSettings.noneText]).binding(for: .bold), nil),
    ]

    return outcomes
}

func shortcutCommandActionChecks() -> [Outcome] {
    let added: [ShortcutAction] = [
        .cardOpenDetails, .cardStart,
        .expandAllRepositories, .collapseAllRepositories,
    ]
    let command = ShortcutBinding(key: "j", modifiers: .command)
    var outcomes: [Outcome] = [
        expectEqual("shortcut command: the card and sidebar actions have no default",
                    added.compactMap(\.defaultBinding).count, 0),
        expectEqual("shortcut id: the existing ids keep their text",
                    [ShortcutAction.newNote, .addSelectionToBoard, .bold, .showNotes, .showBoard, .heading1]
                        .map(\.rawValue),
                    ["newNote", "addSelectionToBoard", "bold", "showNotes", "showBoard", "heading1"]),
    ]
    for action in added {
        outcomes.append(expectEqual(
            "shortcut override: \(action.rawValue) reads back a stored binding",
            ShortcutSettings(stored: [action.rawValue: command.display]).binding(for: action), command
        ))
    }
    return outcomes
}

func shortcutMatchChecks() -> [Outcome] {
    let panelActions: [ShortcutAction] = [.newNote, .bold, .heading1, .heading2, .heading3]
    let command = ShortcutBinding(key: "n", modifiers: .command)
    let commandB = ShortcutBinding(key: "b", modifiers: .command)
    var settings = ShortcutSettings()
    var outcomes: [Outcome] = [
        expectEqual("shortcut match: a default binding finds its action",
                    settings.action(for: command, among: panelActions), .newNote),
        expectEqual("shortcut match: a binding outside the list finds nothing",
                    settings.action(for: ShortcutBinding(key: "2", modifiers: .command), among: panelActions), nil),
        expectEqual("shortcut match: a binding the list does not name finds nothing",
                    settings.action(for: command, among: [.bold, .heading1]), nil),
    ]
    _ = settings.assign(nil, to: .bold)
    outcomes.append(expectEqual("shortcut match: a removed shortcut finds nothing",
                                settings.action(for: commandB, among: panelActions), nil))
    _ = settings.assign(ShortcutBinding(key: "j", modifiers: .command), to: .heading2)
    outcomes += [
        expectEqual("shortcut match: an overridden binding finds its action",
                    settings.action(for: ShortcutBinding(key: "j", modifiers: .command), among: panelActions), .heading2),
        expectEqual("shortcut match: the replaced default finds nothing",
                    settings.action(for: ShortcutBinding(key: "j", modifiers: .command), among: [.bold]), nil),
    ]
    return outcomes
}
