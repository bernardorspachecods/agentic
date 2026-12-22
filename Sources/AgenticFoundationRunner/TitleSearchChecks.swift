import Foundation
import AgenticCore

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
