import Foundation
import AgenticCore

/// `imageURL(forReference:)`: valid, missing, traversal, absolute and symlink references.
func imageReferenceChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("notes", isDirectory: true)
        let folder = NotesFolder(root: root, now: fixedClock(Date(timeIntervalSince1970: 1_700_000_000.5)))
        let saved = try folder.saveImage(data: Data([9]), fileExtension: "png")
        let outside = base.appendingPathComponent("outside.png")
        try write(outside, "outside")
        try write(base.appendingPathComponent("outdir/x.png"), "outdir")
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("assets/link.png"), withDestinationURL: outside
        )
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("linkdir"), withDestinationURL: base.appendingPathComponent("outdir")
        )
        let name = String(saved.dropFirst("assets/".count))

        var outcomes = [expectEqual("a valid relative reference resolves inside the root",
                                    folder.imageURL(forReference: saved)?.standardizedFileURL.path,
                                    root.appendingPathComponent(saved).standardizedFileURL.path)]
        outcomes.append(expect("a bare name (![[Name]]) resolves in assets/",
                               folder.imageURL(forReference: name) != nil))
        outcomes.append(expect("an absolute path inside the root resolves",
                               folder.imageURL(forReference: root.appendingPathComponent(saved).path) != nil))
        outcomes.append(expect("a missing image resolves to nil", folder.imageURL(forReference: "assets/nope.png") == nil))
        outcomes.append(expect("../ out of the root resolves to nil", folder.imageURL(forReference: "../outside.png") == nil))
        outcomes.append(expect("assets/../../ out of the root resolves to nil",
                               folder.imageURL(forReference: "assets/../../outside.png") == nil))
        outcomes.append(expect("a percent-encoded ../ resolves to nil",
                               folder.imageURL(forReference: "..%2Foutside.png") == nil))
        outcomes.append(expect("an absolute path outside the root resolves to nil",
                               folder.imageURL(forReference: outside.path) == nil))
        outcomes.append(expect("a link inside assets/ to a file outside resolves to nil",
                               folder.imageURL(forReference: "assets/link.png") == nil))
        outcomes.append(expect("a directory link to outside resolves to nil",
                               folder.imageURL(forReference: "linkdir/x.png") == nil))
        outcomes.append(expect("the outside files exist, so nil is the containment result",
                               exists(outside) && exists(base.appendingPathComponent("outdir/x.png"))))
        return outcomes
    }
}

/// An `assets/` folder that is a link out of the root is refused, not written through.
func imageAssetsLinkChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("notes", isDirectory: true)
        let outdir = base.appendingPathComponent("outdir", isDirectory: true)
        try FileManager.default.createDirectory(at: outdir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("assets"), withDestinationURL: outdir
        )
        let folder = NotesFolder(root: root, now: fixedClock(Date(timeIntervalSince1970: 1_700_000_000.5)))
        let source = base.appendingPathComponent("photo.png")
        try write(source, "p")
        let saveOutcome = expectThrows("saveImage through an assets link out of the root throws unsafeLocation",
                                       .unsafeLocation("assets")) {
            try folder.saveImage(data: Data([1]), fileExtension: "png")
        }
        let importOutcome = expectThrows("importImage through an assets link out of the root throws unsafeLocation",
                                         .unsafeLocation("assets")) { try folder.importImage(from: source) }
        let outdirEntries = try FileManager.default.contentsOfDirectory(atPath: outdir.path)
        return [
            saveOutcome,
            importOutcome,
            expect("nothing was written into the outside folder", outdirEntries.isEmpty,
                   "found \(outdirEntries)"),
        ]
    }
}
