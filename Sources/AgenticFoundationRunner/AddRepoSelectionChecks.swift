import Foundation
import AgenticCore

/// `AddRepoSelection`: which listed repo or folder outside the list the "New To-do" form creates its to-do in.
func addRepoSelectionChecks() throws -> [Outcome] {
    try withSandbox { base in
        let real = base.appendingPathComponent("Real", isDirectory: true)
        let outside = base.appendingPathComponent("Outside", isDirectory: true)
        let listedB = base.appendingPathComponent("ListedB", isDirectory: true)
        for folder in [real, outside, listedB] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        let link = base.appendingPathComponent("Link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)
        let available = [
            Repo(id: "a", name: "A", path: real.path),
            Repo(id: "b", name: "B", path: listedB.path),
        ]
        let outsideCanonical = Repo.canonicalPath(outside.path)

        var picked = AddRepoSelection(repoID: "b")
        picked.pick(folder: outside.path, available: available)
        var discarded = picked
        discarded.select(repoID: "b")
        var selectingOutside = AddRepoSelection(repoID: "b")
        selectingOutside.pick(folder: real.path, available: available)
        var symlinked = AddRepoSelection(repoID: "b")
        symlinked.pick(folder: link.path, available: available)
        var trailingSlash = AddRepoSelection(repoID: "b")
        trailingSlash.pick(folder: real.path + "/", available: available)
        var replaced = picked
        replaced.pick(folder: base.path, available: available)
        var rechosen = picked
        rechosen.select(repoID: "b")
        var noRepo = AddRepoSelection(repoID: nil)
        noRepo.pick(folder: outside.path, available: available)

        let everyChoice = AddTaskChoice.allCases.allSatisfy { choice in
            picked.target(for: choice) == (choice.allowsFolderOutsideList ? .folder(outsideCanonical) : .listed("b"))
                && discarded.target(for: choice) == .listed("b")
                && AddRepoSelection(repoID: "b").target(for: choice) == .listed("b")
                && AddRepoSelection(repoID: nil).target(for: choice) == nil
        }

        return [
            expect("add repo selection: every choice targets the folder outside the list only under Task and Claude",
                   everyChoice),
            expectEqual("add repo selection: a folder outside the list is stored as its canonical path",
                        picked.otherFolder, outsideCanonical),
            expectEqual("add repo selection: picking a folder outside the list keeps the listed repo",
                        picked.repoID, "b"),
            expectEqual("add repo selection: a start uses the folder outside the list",
                        picked.target(for: .start), .folder(outsideCanonical)),
            expectEqual("add repo selection: Claude uses the folder outside the list",
                        picked.target(for: .session), .folder(outsideCanonical)),
            expectEqual("add repo selection: add uses the listed repo chosen before",
                        picked.target(for: .add), .listed("b")),
            expectEqual("add repo selection: note uses the listed repo chosen before",
                        picked.target(for: .note), .listed("b")),
            expectEqual("add repo selection: the folder's name is its last path component",
                        picked.otherFolderName, "Outside"),
            expectEqual("add repo selection: a folder that is a listed repo selects it",
                        selectingOutside.otherFolder, nil),
            expectEqual("add repo selection: a folder that is a listed repo selects that repo",
                        selectingOutside.repoID, "a"),
            expectEqual("add repo selection: a symbolic link to a listed repo selects it",
                        symlinked.repoID, "a"),
            expectEqual("add repo selection: a symbolic link to a listed repo leaves no folder outside the list",
                        symlinked.otherFolder, nil),
            expectEqual("add repo selection: a trailing slash on a listed repo selects it",
                        trailingSlash.repoID, "a"),
            expectEqual("add repo selection: a trailing slash on a listed repo leaves no folder outside the list",
                        trailingSlash.otherFolder, nil),
            expectEqual("add repo selection: picking another folder replaces the one in use",
                        replaced.otherFolder, Repo.canonicalPath(base.path)),
            expectEqual("add repo selection: choosing a listed repo discards the folder outside the list",
                        discarded.otherFolder, nil),
            expectEqual("add repo selection: after a listed repo is chosen, a start uses that repo",
                        discarded.target(for: .start), .listed("b")),
            expectEqual("add repo selection: a start in the folder outside the list leaves the remembered repo",
                        picked.target(for: .start)?.listedRepoID, nil),
            expectEqual("add repo selection: a listed target is the one remembered",
                        AddRepoTarget.listed("a").listedRepoID, "a"),
            expect("add repo selection: the folder outside the list survives add and note and is used again by a start",
                   picked.target(for: .add) == .listed("b")
                       && picked.target(for: .note) == .listed("b")
                       && picked.target(for: .start) == .folder(outsideCanonical)),
            expectEqual("add repo selection: choosing the listed repo in use discards the folder for start",
                        rechosen.target(for: .start), .listed("b")),
            expectEqual("add repo selection: choosing the listed repo in use discards the folder for add",
                        rechosen.target(for: .add), .listed("b")),
            expectEqual("add repo selection: choosing the listed repo in use discards the folder for note",
                        rechosen.target(for: .note), .listed("b")),
            expectEqual("add repo selection: no repo chosen and no folder outside the list gives nil",
                        AddRepoSelection(repoID: nil).target(for: .add), nil),
            expectEqual("add repo selection: no repo chosen still starts in the folder outside the list",
                        noRepo.target(for: .start), .folder(outsideCanonical)),
            expect("add repo selection: the folder outside the list is for Task and Claude only",
                   AddRepoTarget.folder(outsideCanonical).isAllowed(for: .start)
                       && AddRepoTarget.folder(outsideCanonical).isAllowed(for: .session)
                       && !AddRepoTarget.folder(outsideCanonical).isAllowed(for: .add)
                       && !AddRepoTarget.folder(outsideCanonical).isAllowed(for: .note)),
            expect("add repo selection: a listed repo is allowed for every choice",
                   AddTaskChoice.allCases.allSatisfy { AddRepoTarget.listed("a").isAllowed(for: $0) }),
        ]
    }
}
