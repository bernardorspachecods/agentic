import AgenticCore
import Foundation

extension BuildChannel {
    static let current = BuildChannel(
        infoValue: Bundle.main.object(forInfoDictionaryKey: infoPlistKey) as? String
    )
}
