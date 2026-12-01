import AgenticCore
import Foundation

extension VoiceFiler {
    static var app: VoiceFiler {
        let folder = Bundle.main.resourceURL ?? Bundle.main.bundleURL
        return VoiceFiler(client: LocalModelClient(entry: entry, folder: folder))
    }
}
