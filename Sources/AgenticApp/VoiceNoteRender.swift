#if DEBUG
import AppKit
import SwiftUI

/// `--render-voice-note <out-dir>`: draws every state of the voice note panel into PNG files, in light and
/// dark, and exits. The app is `.prohibited` and no window is ordered on screen, so no focus moves and no
/// window appears. It writes into `<out-dir>` and a temporary folder only.
@MainActor
enum VoiceNoteRender {
    static let argument = "--render-voice-note"

    /// True when the app was started to render, so `AgenticMain` runs this instead of the app.
    static var isRequested: Bool {
        CommandLine.arguments.contains(argument)
    }

    /// Writes the PNGs and returns the exit status: 0 on success, 2 without an output folder, 1 on failure.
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

    /// Draws `VoiceNoteView` in a hosting view inside a window that is never ordered on screen, sized as the
    /// presenter sizes the panel, on the window background of the panel.
    private static func write(
        _ item: VoiceNoteRenderCase, appearance: NSAppearance.Name, suffix: String, to folder: URL
    ) throws {
        let hosting = NSHostingView(rootView: VoiceNoteView(model: item.model))
        let look = NSAppearance(named: appearance)
        // The window material of the panel's background, so the text has the ground it has on screen.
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
            // The field holds its own text, so the case sets it on the field's text view before the size is taken.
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

    /// The dictation field's text view, found in the view tree of the case.
    private static func findTextView(in view: NSView) -> DictationTextView? {
        if let field = view as? DictationTextView { return field }
        for child in view.subviews {
            if let field = findTextView(in: child) { return field }
        }
        return nil
    }
}
#endif
