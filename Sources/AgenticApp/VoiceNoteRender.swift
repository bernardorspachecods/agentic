#if DEBUG
import AppKit
import SwiftUI

@MainActor
enum VoiceNoteRender {
    static let argument = "--render-voice-note"

    static var isRequested: Bool {
        CommandLine.arguments.contains(argument)
    }

    static func run() -> Int32 {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: argument), index + 1 < arguments.count else {
            fputs("usage: Agentic \(argument) <out-dir>\n", stderr)
            return 2
        }
        NSApplication.shared.setActivationPolicy(.prohibited)
        let output = URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
        let temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent("agentic-voice-note-render", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
            let repos = try VoiceNoteRenderFixtures.repos(in: temporary)
            for item in VoiceNoteRenderFixtures.cases(repos: repos) {
                try write(item, appearance: .aqua, suffix: "light", to: output)
                try write(item, appearance: .darkAqua, suffix: "dark", to: output)
            }
            try? FileManager.default.removeItem(at: temporary)
            return 0
        } catch {
            fputs("render failed: \(error)\n", stderr)
            return 1
        }
    }

    private static func write(
        _ item: VoiceNoteRenderCase, appearance: NSAppearance.Name, suffix: String, to folder: URL
    ) throws {
        let hosting = NSHostingView(rootView: VoiceNoteView(model: item.model))
        let look = NSAppearance(named: appearance)
        let backdrop = NSVisualEffectView()
        backdrop.material = .windowBackground
        backdrop.blendingMode = .withinWindow
        backdrop.state = .active
        backdrop.appearance = look
        backdrop.addSubview(hosting)
        let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = look
        window.contentView = backdrop
        hosting.layoutSubtreeIfNeeded()
        if !item.typedText.isEmpty {
            guard let field = findTextView(in: backdrop) else { throw CocoaError(.fileReadUnknown) }
            field.string = item.typedText
        }
        hosting.setFrameSize(hosting.fittingSize)
        backdrop.setFrameSize(hosting.frame.size)
        hosting.layoutSubtreeIfNeeded()
        guard let bitmap = backdrop.bitmapImageRepForCachingDisplay(in: backdrop.bounds) else {
            throw CocoaError(.fileWriteUnknown)
        }
        backdrop.cacheDisplay(in: backdrop.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try png.write(to: folder.appendingPathComponent("\(item.name)-\(suffix).png"))
    }

    private static func findTextView(in view: NSView) -> DictationTextView? {
        if let field = view as? DictationTextView { return field }
        for child in view.subviews {
            if let field = findTextView(in: child) { return field }
        }
        return nil
    }
}
#endif
