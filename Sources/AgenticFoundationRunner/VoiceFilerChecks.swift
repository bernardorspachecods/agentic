import Foundation
import AgenticCore

private let voiceFilerRepos = [
    VoiceFilingRepo(id: "r1", name: "desmor-hub", about: "Hub app.", files: [
        VoiceFilingFile(target: .note("notes"), headings: [
            VoiceFilingHeading(level: 2, text: "To do"), VoiceFilingHeading(level: 2, text: "Ideas"),
        ]),
    ]),
    VoiceFilingRepo(id: "r2", name: "data-science", about: "Papers.", files: [
        VoiceFilingFile(target: .note("notes"), headings: [VoiceFilingHeading(level: 2, text: "Papers to look")]),
    ]),
]

private let voiceAnswer = #"{"response":"{\"repo\":\"desmor-hub\",\"file\":\"notes\",\"section\":\"To do\",\"new_section\":false,\"line\":\"- [ ] Buy milk\"}","homelab":{"host":"devlab","model":"gpt-oss:20b","fallback":false}}"#

/// `VoiceFiler` with a fake command: the request it builds, a good answer, a bad answer and the
/// client's errors passing through.
func voiceFilerChecks() async throws -> [Outcome] {
    var outcomes = [Outcome]()
    let transcript = "lembra-me de comprar leite"

    let fake = HomelabFake(stdout: voiceAnswer)
    let (proposal, source) = try await VoiceFiler(client: homelabClient(fake))
        .file(transcript: transcript, repos: voiceFilerRepos, today: "29 November")
    outcomes.append(expectEqual("voice filer: what answered is returned", source,
                                LocalModelSource(host: "devlab", model: "gpt-oss:20b", isFallback: false)))
    outcomes.append(expectEqual("voice filer: a good answer names the repository", proposal.repoID, "r1"))
    outcomes.append(expectEqual("voice filer: a good answer names the section", proposal.section, "To do"))
    outcomes.append(expectEqual("voice filer: an existing section is not new", proposal.isNewSection, false))
    outcomes.append(expect("voice filer: the line keeps the idea", proposal.line.contains("Buy milk")))
    outcomes.append(expectEqual("voice filer: the file is the one the model named", proposal.target, .note("notes")))

    let sent = sentObject(fake.calls.first)
    outcomes.append(expectEqual("voice filer: the request asks the filing entry",
                                Array(fake.calls.first?.arguments.prefix(2) ?? []), ["llm", "filing"]))
    outcomes.append(expect("voice filer: the prompt is never in the arguments",
                           fake.calls.first?.arguments.contains { $0.contains(transcript) } == false))
    outcomes.append(expectEqual("voice filer: the request asks for low thinking",
                                sent["think"] as? String, "low"))
    outcomes.append(expect("voice filer: the prompt carries the transcript and today",
                           (sent["prompt"] as? String)?.contains(transcript) == true
                               && (sent["prompt"] as? String)?.contains("Today is 29 November.") == true))
    let format = sent["format"] as? [String: Any]
    outcomes.append(expectEqual("voice filer: the schema requires the five fields",
                                format?["required"] as? [String],
                                ["repo", "file", "section", "new_section", "line"]))
    let fileEnum = (format?["properties"] as? [String: Any])
        .flatMap { ($0["file"] as? [String: Any])?["enum"] as? [String] }
    outcomes.append(expectEqual("voice filer: the schema lists the files and new",
                                fileEnum, ["notes", "new"]))
    let repoEnum = (format?["properties"] as? [String: Any])
        .flatMap { ($0["repo"] as? [String: Any])?["enum"] as? [String] }
    outcomes.append(expectEqual("voice filer: the schema lists the repositories and inbox",
                                repoEnum, ["desmor-hub", "data-science", "inbox"]))
    let options = sent["options"] as? [String: Any]
    outcomes.append(expectEqual("voice filer: the context length is 4096", options?["num_ctx"] as? Int, 4096))
    outcomes.append(expectEqual("voice filer: the temperature is 0", options?["temperature"] as? Double, 0))

    let bad = HomelabFake(stdout: #"{"response":"not json","homelab":{"host":"devlab","model":"m","fallback":false}}"#)
    let badError = await thrownError {
        try await VoiceFiler(client: homelabClient(bad))
            .file(transcript: transcript, repos: voiceFilerRepos, today: "29 November")
    }
    outcomes.append(expectEqual("voice filer: a bad answer is badModelAnswer",
                                badError as? VoiceFilingError, .badModelAnswer))

    let none = HomelabFake(status: 3)
    let noneError = await thrownError {
        try await VoiceFiler(client: homelabClient(none))
            .file(transcript: transcript, repos: voiceFilerRepos, today: "29 November")
    }
    outcomes.append(expectEqual("voice filer: a client error passes through unchanged",
                                noneError as? LocalModelError, .noModelAvailable))
    outcomes += try await voiceFilerReviseChecks()
    return outcomes
}

/// `VoiceFiler.revise`: the revision prompt goes to the model, and its answer is the proposal.
private func voiceFilerReviseChecks() async throws -> [Outcome] {
    var outcomes = [Outcome]()
    let revised = #"{"response":"{\"repo\":\"desmor-hub\",\"file\":\"notes\",\"section\":\"Ideas\",\"new_section\":false,\"line\":\"- [ ] Buy milk\"}","homelab":{"host":"devlab","model":"gpt-oss:20b","fallback":false}}"#
    let fake = HomelabFake(stdout: revised)
    let original = VoiceFilingProposal(repoID: "r1", section: "To do", isNewSection: false,
                                       line: "- [ ] Buy milk", target: .note("notes"))
    let (proposal, source) = try await VoiceFiler(client: homelabClient(fake))
        .revise(original, instruction: "põe nas Ideias", repos: voiceFilerRepos, today: "29 November")
    outcomes.append(expectEqual("voice filer: a revision returns what answered", source.host, "devlab"))
    outcomes.append(expectEqual("voice filer: a revision returns the corrected section", proposal.section, "Ideas"))
    outcomes.append(expectEqual("voice filer: a revision keeps the file", proposal.target, .note("notes")))
    let sent = sentObject(fake.calls.first)
    let prompt = sent["prompt"] as? String ?? ""
    outcomes.append(expect(
        "voice filer: a revision sends the correction and the draft",
        prompt.contains("The owner's correction (spoken or typed): \"põe nas Ideias\"")
            && prompt.contains(#""repo":"desmor-hub""#) && prompt.contains("Return the whole proposal again")
    ))
    return outcomes
}
