import Foundation
import AgenticCore

/// Checks task edit arguments, its temporary body file, the updated task, and a refusal from `bkf`.
func bkfClientEditChecks() throws -> [Outcome] {
    let bodySeen = BkfBox<String>()
    let recorder = BkfRecorder { arguments in
        if let index = arguments.firstIndex(of: "--body-file"),
           let text = try? String(contentsOfFile: arguments[index + 1], encoding: .utf8) {
            bodySeen.value = text
        }
        return ProcessResult(status: 0, stdout: bkfSampleEditedTask, stderr: "")
    }
    let edited = try bkfTestClient(recorder).edit(id: "t-001", title: "Edited title", body: "Edited body\nline two")
    let call = recorder.calls.first
    let arguments = call?.arguments ?? []
    let bodyPath = call?.arguments.firstIndex(of: "--body-file").map { arguments[$0 + 1] }

    let refusalRecorder = BkfRecorder { _ in
        ProcessResult(status: 1, stdout: "", stderr: "bkf task: task is no longer editable\n")
    }
    let refusal: BkfError? = {
        do {
            _ = try bkfTestClient(refusalRecorder).edit(id: "t-001", title: "Edited title", body: "Draft")
            return nil
        } catch let error as BkfError {
            return error
        } catch {
            return nil
        }
    }()
    let refusalArguments = refusalRecorder.calls.first?.arguments ?? []
    let refusalPath = refusalArguments.firstIndex(of: "--body-file").map { refusalArguments[$0 + 1] }

    return [
        expectEqual("bkf client: edit passes id and title", Array(arguments.prefix(5)),
                    ["task", "edit", "t-001", "--title", "Edited title"]),
        expectEqual("bkf client: edit passes the body file and JSON flag",
                    [arguments.dropFirst(5).first, arguments.last], ["--body-file", "--json"]),
        expectEqual("bkf client: edit writes the body to the temporary file", bodySeen.value, "Edited body\nline two"),
        expect("bkf client: edit removes the body file after success",
               bodyPath.map { !exists(URL(fileURLWithPath: $0)) } ?? false, "the body file remains"),
        expectEqual("bkf client: edit decodes the updated task", edited.title, "Edited title"),
        expectEqual("bkf client: edit preserves bkf's refusal message", refusal,
                    .refused("task is no longer editable")),
        expect("bkf client: edit removes the body file after refusal",
               refusalPath.map { !exists(URL(fileURLWithPath: $0)) } ?? false, "the body file remains"),
    ]
}
