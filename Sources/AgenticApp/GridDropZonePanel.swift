import AgenticCore
import AppKit
import SwiftUI

@MainActor
final class GridDropZonePanel {
    private var panel: NSPanel?
    private var shown: WindowBounds?

    func update(cell: WindowBounds?) {
        guard let cell else {
            hide()
            return
        }
        let panel = panel ?? makePanel()
        self.panel = panel
        guard let frame = Self.appKitFrame(of: cell) else { return }
        guard shown != nil else {
            show(panel, at: frame)
            shown = cell
            return
        }
        if cell != shown {
            animate { panel.animator().setFrame(frame, display: true) }
            shown = cell
        }
    }

    private func show(_ panel: NSPanel, at frame: NSRect) {
        panel.alphaValue = 0
        panel.setFrame(frame, display: false)
        Foreground.showOverlay(panel)
        animate { panel.animator().alphaValue = 1 }
    }

    private func hide() {
        guard shown != nil, let panel else { return }
        shown = nil
        animate({ panel.animator().alphaValue = 0 }, completion: { [weak self] in
            MainActor.assumeIsolated {
                if self?.shown == nil, let panel = self?.panel { Foreground.hide(panel) }
            }
        })
    }

    private func animate(_ changes: () -> Void, completion: (@Sendable () -> Void)? = nil) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = DesignSystem.gridDropZoneDuration
            changes()
        }, completionHandler: completion)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: GridDropZoneView())
        Foreground.floatPanel(panel)
        return panel
    }

    private static func appKitFrame(of bounds: WindowBounds) -> NSRect? {
        guard let height = NSScreen.screens.first?.frame.height else { return nil }
        return NSRect(x: CGFloat(bounds.left), y: height - CGFloat(bounds.bottom),
                      width: CGFloat(bounds.width), height: CGFloat(bounds.height))
    }
}

struct GridDropZoneView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: DesignSystem.gridDropZoneCornerRadius)
            .strokeBorder(DesignSystem.gridDropZoneBorder, lineWidth: DesignSystem.gridDropZoneBorderWidth)
    }
}
