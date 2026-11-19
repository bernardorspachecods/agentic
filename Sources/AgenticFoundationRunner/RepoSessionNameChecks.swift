import Foundation
import AgenticCore

/// `Repo.sessionName`: the exact rule for ordinary names, and its guarantees for hostile ones.
func repoSessionNameChecks() throws -> [Outcome] {
    let id = "3F2A9C1E-0000-4000-8000-000000000000"
    func session(_ name: String, id: String = id) -> String {
        Repo(id: id, name: name, path: "/tmp/repo").sessionName
    }
    return [
        expectEqual("session name: plain words, lowercase id prefix",
                    session("Meu Projeto"), "agentic-meu-projeto-3f2a9c"),
        expectEqual("session name: accents are folded", session("Ação Côté"), "agentic-acao-cote-3f2a9c"),
        expectEqual("session name: emoji-only name becomes repo", session("🚀🔥"), "agentic-repo-3f2a9c"),
        expectEqual("session name: other scripts become repo", session("日本語"), "agentic-repo-3f2a9c"),
        expectEqual("session name: blank name becomes repo", session("   "), "agentic-repo-3f2a9c"),
        expectEqual("session name: empty name becomes repo", session(""), "agentic-repo-3f2a9c"),
        expectEqual("session name: runs of symbols become one dash",
                    session("a -- b //c"), "agentic-a-b-c-3f2a9c"),
        expectEqual("session name: an empty id adds no suffix", session("Alpha", id: ""), "agentic-alpha"),
        expectEqual("session name: id prefix is lowercased", session("X", id: "ABCDEF-1"), "agentic-x-abcdef"),
    ] + hostileSessionNameOutcomes() + [
        expect("session name: same name, different ids differ",
               session("Same", id: "aaaaaa-1") != session("Same", id: "bbbbbb-1"),
               "both gave \(session("Same", id: "aaaaaa-1"))"),
        expect("session name: a very long name is at most 48 characters",
               session(String(repeating: "longo-", count: 60)).count == 48,
               "length \(session(String(repeating: "longo-", count: 60)).count)"),
    ]
}

/// Quote, `;`, `$`, newline, dots, colons and unicode: each must still give a tmux-safe name.
private func hostileSessionNameOutcomes() -> [Outcome] {
    let names = [
        "x;rm -rf $HOME", "it's \"quoted\"", "linha\nnova", "v1.2: beta", "tab\tname",
        "emoji 🎉 mix", "ünïcödé ñ", "`cmd` & (pipe) | <x>", "..", ":", "/abs/path",
        String(repeating: "longo-", count: 60),
    ]
    return names.map { name in
        let session = Repo(id: "3F2A9C1E", name: name, path: "/tmp/repo").sessionName
        let valid = session.wholeMatch(of: /agentic-[a-z0-9-]+/) != nil
            && session.count <= 48 && !session.contains(".") && !session.contains(":")
        return expect("session name is tmux-safe for \(name.debugDescription)", valid, "got \(session)")
    }
}
