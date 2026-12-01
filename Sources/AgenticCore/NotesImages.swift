import Foundation

extension NotesFolder {
    public func saveImage(data: Data, fileExtension: String) throws -> String {
        let ext = try NoteRules.imageExtension(fileExtension)
        try ensureAssetsFolder()
        let name = try uniqueAssetName(stem: epochStamp(), ext: ext)
        try data.write(to: assetURL(named: name), options: .withoutOverwriting)
        return relativeAssetPath(name)
    }

    public func importImage(from fileURL: URL) throws -> String {
        try ensureAssetsFolder()
        let stem = NoteRules.safeNamePart(fileURL.deletingPathExtension().lastPathComponent)
        let ext = (try? NoteRules.imageExtension(fileURL.pathExtension)) ?? ""
        let prefix = "\(epochStamp())-\(stem.isEmpty ? "image" : stem)"
        let name = try uniqueAssetName(stem: prefix, ext: ext)
        try FileManager.default.copyItem(at: fileURL, to: assetURL(named: name))
        return relativeAssetPath(name)
    }

    public func markdownImage(forRelativePath path: String) -> String {
        "![](\(path))"
    }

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

    public func assetNames() -> [String] {
        guard isInsideRoot(assetsURL),
              let names = try? FileManager.default.contentsOfDirectory(atPath: assetsURL.path) else { return [] }
        return names.filter { !$0.hasPrefix(".") }.sorted()
    }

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

    private func ensureAssetsFolder() throws {
        try prepareRoot()
        try FileManager.default.createDirectory(at: assetsURL, withIntermediateDirectories: true)
        guard isInsideRoot(assetsURL) else {
            throw NotesError.unsafeLocation(scheme.assetsFolderName)
        }
    }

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
