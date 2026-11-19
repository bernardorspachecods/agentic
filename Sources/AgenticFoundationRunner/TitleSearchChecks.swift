import Foundation
import AgenticCore

/// The title rule, checked directly on its pure function and through `list()`.
func titleChecks() throws -> [Outcome] {
    let untitled = NoteRules.untitledTitle
    return [
        expectEqual("title of an empty text is the untitled constant", NoteRules.title(of: ""), untitled),
        expectEqual("title of blank lines is the untitled constant", NoteRules.title(of: "  \n\t\n \n"), untitled),
        expectEqual("title of only # is the untitled constant", NoteRules.title(of: "#"), untitled),
        expectEqual("title strips ### and spaces", NoteRules.title(of: "###   Hello  "), "Hello"),
        expectEqual("title skips leading blank lines", NoteRules.title(of: "\n\n# Second\nbody"), "Second"),
        expectEqual("title skips a # line with no text", NoteRules.title(of: "#\n# Real"), "Real"),
        expectEqual("title is the first line with text", NoteRules.title(of: "Plain first\n# Heading"), "Plain first"),
        expectEqual("title of CRLF text", NoteRules.title(of: "# Windows\r\nbody"), "Windows"),
    ]
}

/// Search over id and text: case, diacritics, word order, blank query and no match.
func searchChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base, now: fixedClock(localDate(2026, 1, 2, 3, 4)))
        try folder.write(try writeNamed(folder, "reuniao"), text: "# Reunião de ação\nPauta: orçamento\n")
        try folder.write(try writeNamed(folder, "ideias"), text: "# Ideias\nlista de compras\n")
        try folder.write(try writeNamed(folder, "diario"), text: "# Diário\nhoje fui à praia\n")

        let all = try folder.list().map(\.id)
        return [
            expectEqual("search is case-insensitive", try folder.search("ACAO").map(\.id), ["reuniao"]),
            expectEqual("search ignores diacritics in the query", try folder.search("Reunião").map(\.id), ["reuniao"]),
            expectEqual("search matches accented text by plain letters", try folder.search("praia").map(\.id), ["diario"]),
            expectEqual("search needs every word, in any order",
                        try folder.search("orcamento acao").map(\.id), ["reuniao"]),
            expectEqual("search with words from two notes finds nothing",
                        try folder.search("orcamento compras").map(\.id), []),
            expectEqual("search matches the id", try folder.search("ideias").map(\.id), ["ideias"]),
            expectEqual("blank query returns list()", try folder.search("   ").map(\.id), all),
            expectEqual("empty query returns list()", try folder.search("").map(\.id), all),
            expectEqual("search with no match is empty", try folder.search("inexistente").map(\.id), []),
        ]
    }
}

/// Creates a note with a fixed id by writing the file directly, so the search ids are known.
private func writeNamed(_ folder: NotesFolder, _ id: String) throws -> String {
    try Data().write(to: folder.root.appendingPathComponent("\(id).md"))
    return id
}

/// The marker removal of the title rule: the examples the brief fixes, and the cases that must stay.
func titleMarkerChecks() throws -> [Outcome] {
    let untitled = NoteRules.untitledTitle
    return [
        expectEqual("title drops bold markers around a whole line", NoteRules.title(of: "**hey ho ware**"), "hey ho ware"),
        expectEqual("title drops bold markers inside a heading", NoteRules.title(of: "# Plan **A**"), "Plan A"),
        expectEqual("title drops a task marker", NoteRules.title(of: "- [ ] buy milk"), "buy milk"),
        expectEqual("title drops quote and list markers together", NoteRules.title(of: "> - item"), "item"),
        expectEqual("title drops one emphasis underscore pair", NoteRules.title(of: "_italic_"), "italic"),
        expectEqual("title keeps underscores inside a word", NoteRules.title(of: "snake_case_name"), "snake_case_name"),
        expectEqual("title keeps a star between digits", NoteRules.title(of: "2*3"), "2*3"),
        expectEqual("title of only *** is the untitled constant", NoteRules.title(of: "***"), untitled),
        expectEqual("title of *** falls through to the next line", NoteRules.title(of: "***\nNext"), "Next"),
    ]
}
