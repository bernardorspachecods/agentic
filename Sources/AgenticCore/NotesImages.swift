import Foundation

/// Images live in the scheme's assets folder under the root (`assets/`, or `.notes-assets/` in a
/// repository), never listed as notes. Paths below are shown for the default scheme.
extension NotesFolder {
    /// Writes image bytes to `assets/<epoch-ms>.<ext>` and returns the relative path `assets/<name>`.
    public func saveImage(data: Data, fileExtension: String) throws -> String {
        let ext = try NoteRules.imageExtension(fileExtension)
        try ensureAssetsFolder()
        let name = try uniqueAssetName(stem: epochStamp(), ext: ext)
        try data.write(to: assetURL(named: name), options: .withoutOverwriting)
        return relativeAssetPath(name)
    }

    /// Copies an existing image into `assets/` as `<epoch-ms>-<safe name>` and returns the relative path.
    public func importImage(from fileURL: URL) throws -> String {
        try ensureAssetsFolder()
        let stem = NoteRules.safeNamePart(fileURL.deletingPathExtension().lastPathComponent)
        let ext = (try? NoteRules.imageExtension(fileURL.pathExtension)) ?? ""
        let prefix = "\(epochStamp())-\(stem.isEmpty ? "image" : stem)"
        let name = try uniqueAssetName(stem: prefix, ext: ext)
        try FileManager.default.copyItem(at: fileURL, to: assetURL(named: name))
        return relativeAssetPath(name)
    }

    /// The standard Markdown image for a relative asset path: `![](assets/<name>)`.
    public func markdownImage(forRelativePath path: String) -> String {
        "![](\(path))"
    }

    /// The file URL a Markdown image reference points to, or nil when the reference leaves the root
    /// (`..`, an absolute path outside, a link leading out) or the file does not exist.
    /// A reference with no `/` (the bare name of `![[Name]]`) is looked up in `assets/`.
    public func imageURL(forReference reference: String) -> URL? {
        let trimmed = reference.trimmingCharacters(in: .whitespacesAndNewlines)
        let decoded = trimmed.removingPercentEncoding ?? trimmed
        guard !decoded.isEmpty, !decoded.contains("\0") else { return nil }
        if decoded.hasPrefix("/") {
            return existingFile(at: URL(fileURLWithPath: decoded))
        }
        if decoded.contains("/") {
            return existingFile(at: root.appendingPathComponent(decoded))
        }
        return existingFile(at: assetsURL.appendingPathComponent(decoded))
    }

    /// The file names in `assets/`, sorted, without hidden files. Empty when the folder is missing
    /// or is a link out of the root.
    public func assetNames() -> [String] {
        guard isInsideRoot(assetsURL),
              let names = try? FileManager.default.contentsOfDirectory(atPath: assetsURL.path) else { return [] }
        return names.filter { !$0.hasPrefix(".") }.sorted()
    }

    // MARK: - Private

    private var assetsURL: URL {
        root.appendingPathComponent(scheme.assetsFolderName, isDirectory: true)
    }

    private func assetURL(named name: String) -> URL {
        assetsURL.appendingPathComponent(name)
    }

    private func relativeAssetPath(_ name: String) -> String {
        "\(scheme.assetsFolderName)/\(name)"
    }

    private func epochStamp() -> String {
        String(Int64((now().timeIntervalSince1970 * 1000).rounded(.down)))
    }

    /// Creates `assets/` and refuses it when it is a link that leads outside the root.
    private func ensureAssetsFolder() throws {
        try prepareRoot()
        try FileManager.default.createDirectory(at: assetsURL, withIntermediateDirectories: true)
        guard isInsideRoot(assetsURL) else {
            throw NotesError.unsafeLocation(scheme.assetsFolderName)
        }
    }

    /// `stem.ext` if free, otherwise `stem-2.ext`, `stem-3.ext`, ... Never overwrites.
    private func uniqueAssetName(stem: String, ext: String) throws -> String {
        func name(_ base: String) -> String { ext.isEmpty ? base : "\(base).\(ext)" }
        var candidate = name(stem)
        var suffix = 2
        while FileManager.default.fileExists(atPath: assetURL(named: candidate).path) {
            candidate = name("\(stem)-\(suffix)")
            suffix += 1
        }
        return candidate
    }
}
