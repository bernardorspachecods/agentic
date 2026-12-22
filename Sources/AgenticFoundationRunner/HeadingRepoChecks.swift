import Foundation
import AgenticCore

private let headingRepos = [
    "agentic", "ambiente", "bernardopacheco", "bkf", "care_app", "data-science", "desmor-hub",
    "software-factory", "waterpolo_stats",
].map { Repo(id: $0, name: $0, path: "/work/\($0)") }

private func named(_ text: String, selecting marker: String = "task", repos: [Repo] = headingRepos) -> String? {
    let range = (text as NSString).range(of: marker)
    precondition(range.location != NSNotFound, "heading repo check: \(marker) is not in the text")
    return HeadingRepo.match(in: text, at: range.location, repos: repos)?.name
}

func headingRepoNameChecks() -> [Outcome] {
    let daily: [(title: String, repo: String?)] = [
        ("ALL", nil), ("bkf", "bkf"), ("Care", "care_app"), ("waterpolo", "waterpolo_stats"),
        ("desmor-hub", "desmor-hub"), ("homelab", nil), ("Desmor Hub!", "desmor-hub"), ("BKF ##", "bkf"),
        ("water", nil), ("app", nil), ("", nil),
    ]
    let twins = ["care_app", "care-web"].map { Repo(id: $0, name: $0, path: "/work/\($0)") }
    let exactAmongTwins = twins + [Repo(id: "care", name: "care", path: "/work/care")]
    return daily.map { title, repo in
        expectEqual("heading repo: ### \(title) names \(repo ?? "none")", named("### \(title)\ntask\n"), repo)
    } + [
        expectEqual("heading repo: a first word shared by two repos names neither",
                    named("## care\ntask", repos: twins), nil),
        expectEqual("heading repo: the whole name wins over a shared first word",
                    named("## care\ntask", repos: exactAmongTwins), "care"),
        expectEqual("heading repo: an ambiguous title falls back to the heading above",
                    named("# bkf\n## care\ntask", repos: twins + headingRepos.filter { $0.name == "bkf" }), "bkf"),
    ]
}

func headingRepoStructureChecks() -> [Outcome] {
    let cases: [(name: String, text: String, repo: String?)] = [
        ("no heading names none", "task", nil),
        ("a nested heading inherits", "## bkf\n### ideas\ntask", "bkf"),
        ("the deepest match wins", "## bkf\n### care\ntask", "care_app"),
        ("a sibling does not inherit", "## bkf\n## homelab\ntask", nil),
        ("a shallower heading closes", "## bkf\n# homelab\n### ideas\ntask", nil),
        ("a heading below the selection does not count", "task\n## bkf", nil),
        ("the line after the selection does not count", "## care\ntask\n## bkf", "care_app"),
        ("three leading spaces and a tab make a heading", "   ##\tbkf\ntask", "bkf"),
        ("four leading spaces do not", "    ## bkf\ntask", nil),
        ("no space after # is not a heading", "#bkf\ntask", nil),
        ("seven # is not a heading", "####### bkf\ntask", nil),
        ("a backtick fence hides headings", "## care\n```sh\n# bkf\n```\ntask", "care_app"),
        ("a tilde fence hides headings", "## care\n~~~\n# bkf\n~~~\ntask", "care_app"),
        ("a selection inside a fence keeps the heading above it", "## care\n```\n# bkf\ntask\n```", "care_app"),
        ("another marker does not close a fence", "```\n~~~\n# bkf\ntask", nil),
        ("a shorter run does not close a fence", "````\n```\n# bkf\ntask", nil),
        ("a heading after a closed fence counts", "```\ncode\n````\n# bkf\ntask", "bkf"),
        ("inline triple backticks open no fence", "```a``` b\n# bkf\ntask", "bkf"),
        ("CRLF lines are read", "## bkf\r\n```\r\ncode\r\n```\r\ntask", "bkf"),
        ("the location counts UTF-16 units", "😀😀😀😀😀😀😀😀\ntask\n## bkf", nil),
    ]
    return cases.map { name, text, repo in
        expectEqual("heading repo: \(name)", named(text), repo)
    } + [
        expectEqual("heading repo: a selection starting on the heading counts it",
                    named("## care\n## bkf\n", selecting: "## bkf"), "bkf"),
        expectEqual("heading repo: a selection starting on the heading's title counts it",
                    named("## care\n## bkf\n", selecting: "bkf"), "bkf"),
        expectEqual("heading repo: a selection starting at the end of a line stays on that line",
                    named("## care\n## bkf", selecting: "\n## bkf"), "care_app"),
    ]
}
