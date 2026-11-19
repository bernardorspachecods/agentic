import Foundation
import AgenticCore

/// Fixed clock: 1_700_000_000.5 seconds, so every image name starts with 1700000000500.
private let imageClock = fixedClock(Date(timeIntervalSince1970: 1_700_000_000.5))
private let stamp = "1700000000500"

/// True when a path has no space, no uppercase and only the characters Markdown paths may use.
private func isSafePath(_ path: String) -> Bool {
    let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789./-")
    return path.allSatisfy { allowed.contains($0) }
}

func imageSaveImportChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base.appendingPathComponent("notes"), now: imageClock)
        let bytes = Data([1, 2, 3])
        let saved = try folder.saveImage(data: bytes, fileExtension: ".PNG")
        var outcomes = [expectEqual("saveImage returns assets/<epoch-ms>.<ext>", saved, "assets/\(stamp).png")]
        outcomes.append(expectEqual("saveImage writes the bytes under the returned path",
                                    try Data(contentsOf: folder.root.appendingPathComponent(saved)), bytes))
        let second = try folder.saveImage(data: bytes, fileExtension: "png")
        outcomes.append(expectEqual("saveImage adds -2 when the name is taken", second, "assets/\(stamp)-2.png"))
        let cleaned = try folder.saveImage(data: bytes, fileExtension: "p/n g!")
        outcomes.append(expectEqual("saveImage keeps only letters and digits of the extension",
                                    cleaned, "assets/\(stamp)-3.png"))
        outcomes.append(expectThrows("saveImage with no usable extension throws", .invalidImageExtension("!!")) {
            try folder.saveImage(data: bytes, fileExtension: "!!")
        })
        let listedIDs = try folder.list().map(\.id)
        outcomes.append(expect("saveImage never lists the assets folder as a note", !listedIDs.contains("assets"),
                               "listed \(listedIDs)"))
        return outcomes
    }
}

func imageImportChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base.appendingPathComponent("notes"), now: imageClock)
        let source = base.appendingPathComponent("Foto Ação (1) Final.JPG")
        try write(source, "jpeg")
        let imported = try folder.importImage(from: source)
        var outcomes = [expectEqual("importImage makes the base name safe and prefixes the stamp",
                                    imported, "assets/\(stamp)-foto-acao-1-final.jpg")]
        outcomes.append(expectEqual("importImage copies the file",
                                    contents(folder.root.appendingPathComponent(imported)), "jpeg"))
        outcomes.append(expect("importImage keeps the original file", exists(source)))
        let again = try folder.importImage(from: source)
        outcomes.append(expectEqual("importImage adds -2 when the name is taken", again, "assets/\(stamp)-foto-acao-1-final-2.jpg"))

        let emoji = base.appendingPathComponent("📷 Shot  2.PNG")
        try write(emoji, "png")
        let emojiPath = try folder.importImage(from: emoji)
        outcomes.append(expect("importImage result has no space or uppercase, emoji name",
                               isSafePath(emojiPath), "got \(emojiPath)"))
        outcomes.append(expect("importImage emoji result starts with assets/ and the stamp",
                               emojiPath.hasPrefix("assets/\(stamp)-"), "got \(emojiPath)"))
        return outcomes
    }
}

func imageMarkdownChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base.appendingPathComponent("notes"), now: imageClock)
        return [
            expectEqual("markdownImage is standard Markdown",
                        folder.markdownImage(forRelativePath: "assets/x.png"), "![](assets/x.png)"),
        ]
    }
}

/// `assetNames()` lists the files of `assets/`, so the image provider's fingerprint changes with them.
func imageAssetNamesChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = NotesFolder(root: base.appendingPathComponent("notes"), now: imageClock)
        let before = folder.assetNames()
        let saved = try folder.saveImage(data: Data([1]), fileExtension: "png")
        return [
            expectEqual("assetNames of a missing assets folder is empty", before, []),
            expectEqual("assetNames lists a saved image", folder.assetNames(), [String(saved.dropFirst("assets/".count))]),
        ]
    }
}
