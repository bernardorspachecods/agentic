import AgenticCore
import AppKit
import SwiftUI

/// The key codes the recorder reads by code, because they have no printable character.
enum ShortcutKeyCode {
    static let escape: UInt16 = 53
    static let delete: UInt16 = 51
    static let forwardDelete: UInt16 = 117
}

/// Records key presses with an NSEvent local monitor. The monitor lives only while a row records, and it
/// takes every key press, so the key typed as a shortcut never reaches a field or a menu.
@MainActor
final class ShortcutKeyCapture {
    private var monitor: Any?

    func start(_ handle: @escaping @MainActor (NSEvent) -> Void) {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Local monitors run on the main thread, where AppKit delivers every key event.
            MainActor.assumeIsolated { handle(event) }
            return nil
        }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }
}

extension ShortcutBinding {
    /// The binding a key press makes, or nil when the key has no character (an arrow or a function key).
    @MainActor
    static func from(_ event: NSEvent) -> ShortcutBinding? {
        guard let character = event.charactersIgnoringModifiers?.first else { return nil }
        var modifiers: ShortcutModifiers = []
        let flags = event.modifierFlags
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.command) { modifiers.insert(.command) }
        return ShortcutBinding(key: character, modifiers: modifiers)
    }
}

/// Attaches a recorder to a row: while `isActive`, every key press goes to `onKeyDown`.
struct ShortcutRecording: ViewModifier {
    let isActive: Bool
    let onKeyDown: @MainActor (NSEvent) -> Void
    @State private var capture = ShortcutKeyCapture()

    func body(content: Content) -> some View {
        content
            .onChange(of: isActive) { _, active in
                if active {
                    capture.start(onKeyDown)
                } else {
                    capture.stop()
                }
            }
            .onDisappear { capture.stop() }
    }
}
