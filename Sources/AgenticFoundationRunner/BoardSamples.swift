import AgenticCore

func boardFolder(_ name: String) -> String {
    "/Volumes/Board/\(name)"
}

func boardEntry(_ heading: String, body: String = "", file: String = "backlog.md") -> BacklogEntry {
    BacklogEntry(file: file, heading: heading, body: body, key: "backlog:\(file)#\(heading)")
}
