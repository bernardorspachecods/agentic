import AgenticCore
import Foundation

extension VoiceFiler {
    /// The filer of the app: `homelab.toml` is in the bundle's resources (`scripts/build-app.sh`), and `homelab`
    /// searches the folders above when it is not, so a binary run from `.build` finds the repository's own file.
    static var app: VoiceFiler {
        let folder = Bundle.main.resourceURL ?? Bundle.main.bundleURL
        return VoiceFiler(client: LocalModelClient(entry: entry, folder: folder))
    }
}
