import Foundation
import AgenticCore

private let clock = fixedClock(Date(timeIntervalSince1970: 1_700_000_000.5))
private let stamp = "1700000000500"
private let folderName = ".notes-assets"

/// Images of a repository note: a hidden folder under the repo root, never listed as a note.
func repoNotesImageChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try write(root.appendingPathComponent("notes.md"), "text")
        let folder = NotesFolder(root: root, scheme: .repoNotes, now: clock)
        let bytes = Data([1, 2, 3])

        let saved = try folder.saveImage(data: bytes, fileExtension: "png")
        var outcomes = [
            expectEqual("a repo image is saved under the hidden folder", saved, "\(folderName)/\(stamp).png"),
            expectEqual("a repo image holds the bytes", try Data(contentsOf: root.appendingPathComponent(saved)), bytes),
            expectEqual("a repo image reference is standard Markdown",
                        folder.markdownImage(forRelativePath: saved), "![](\(folderName)/\(stamp).png)"),
            expectEqual("a second repo image adds -2", try folder.saveImage(data: bytes, fileExtension: "png"),
                        "\(folderName)/\(stamp)-2.png"),
        ]

        let source = base.appendingPathComponent("Foto Ação 1.JPG")
        try write(source, "jpg")
        let imported = try folder.importImage(from: source)
        outcomes.append(expectEqual("a repo import keeps the safe original name",
                                    imported, "\(folderName)/\(stamp)-foto-acao-1.jpg"))
        outcomes.append(expectEqual("a repo import copies the file",
                                    contents(root.appendingPathComponent(imported)), "jpg"))

        outcomes.append(expectEqual("the images folder is not a note", try folder.list().map(\.id), ["notes"]))
        outcomes.append(expectEqual("the images are not in the stamps", Set(try folder.stamps().keys), Set(["notes"])))
        outcomes.append(expect("no assets folder is made in the repo", !exists(root.appendingPathComponent("assets"))))

        let name = String(saved.dropFirst("\(folderName)/".count))
        outcomes.append(expect("a repo image reference resolves", folder.imageURL(forReference: saved) != nil))
        outcomes.append(expect("a bare name resolves in the hidden folder", folder.imageURL(forReference: name) != nil))
        outcomes.append(expect("a missing repo image resolves to nil",
                               folder.imageURL(forReference: "\(folderName)/nope.png") == nil))
        let outside = base.appendingPathComponent("outside.png")
        try write(outside, "outside")
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("\(folderName)/link.png"), withDestinationURL: outside
        )
        outcomes.append(expect("the file outside the repo exists", exists(outside)))
        outcomes.append(expect("a reference that climbs out of the repo resolves to nil",
                               folder.imageURL(forReference: "\(folderName)/../../outside.png") == nil))
        outcomes.append(expect("a link inside the images folder to a file outside resolves to nil",
                               folder.imageURL(forReference: "\(folderName)/link.png") == nil))
        outcomes.append(expectEqual("assetNames lists the repo images",
                                    folder.assetNames().count, 4))
        return outcomes
    }
}

/// Saving an image never creates the repo folder, and a hidden folder that is a link out is refused.
func repoNotesImageSafetyChecks() throws -> [Outcome] {
    try withSandbox { base in
        let missing = base.appendingPathComponent("gone", isDirectory: true)
        let missingFolder = NotesFolder(root: missing, scheme: .repoNotes, now: clock)
        var outcomes = [
            expectThrows("saving an image in a missing repo folder throws missingRoot", .missingRoot(missing.path)) {
                try missingFolder.saveImage(data: Data([1]), fileExtension: "png")
            },
        ]
        let source = base.appendingPathComponent("pic.png")
        try write(source, "png")
        outcomes.append(expectThrows("importing an image in a missing repo folder throws missingRoot",
                                     .missingRoot(missing.path)) { try missingFolder.importImage(from: source) })
        outcomes.append(expect("no folder is made for a missing repo", !exists(missing)))

        let root = base.appendingPathComponent("repo", isDirectory: true)
        let outdir = base.appendingPathComponent("outdir", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outdir, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent(folderName), withDestinationURL: outdir
        )
        let folder = NotesFolder(root: root, scheme: .repoNotes, now: clock)
        outcomes.append(expectThrows("saving through a hidden folder that is a link out throws unsafeLocation",
                                     .unsafeLocation(folderName)) {
            try folder.saveImage(data: Data([1]), fileExtension: "png")
        })
        outcomes.append(expectEqual("nothing was written outside the repo", try directoryNames(outdir), []))
        return outcomes
    }
}
