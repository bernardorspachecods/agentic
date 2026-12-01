import AgenticCore
import AppKit
import SwiftUI

enum ShortcutKeyCode {
    static let escape: UInt16 = 53
    static let delete: UInt16 = 51
    static let forwardDelete: UInt16 = 117
}

@MainActor
final class ShortcutKeyCapture {
    private var monitor: Any?

    func start(_ handle: @escaping @MainActor (NSEvent) -> Void) {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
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
