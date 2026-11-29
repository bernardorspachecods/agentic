extension Strings {
    static let microphoneDenied = "Microphone access was denied. Allow it in System Settings under Privacy & Security."
    static let speechDenied = "Speech recognition access was denied. Allow it in System Settings under Privacy & Security."
    static let localeUnsupported = "Speech recognition does not support this language on this Mac."
    static let modelInstallFailed = "The on-device speech model could not be installed. Check the connection and try again."
    static let audioEngineFailed = "The microphone could not be started. Check that an input device is connected."

    static func speechFailure(_ failure: SpeechRecorderFailure) -> String {
        switch failure {
        case .microphoneDenied: microphoneDenied
        case .speechDenied: speechDenied
        case .localeUnsupported: localeUnsupported
        case .modelInstallFailed: modelInstallFailed
        case .audioEngineFailed: audioEngineFailed
        }
    }
}
