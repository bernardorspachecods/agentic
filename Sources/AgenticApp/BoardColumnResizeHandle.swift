import AppKit
import SwiftUI

/// The drag area on the boundary between two board columns: a thin strip of the column spacing, full column
/// height. It shows the left-right cursor while the pointer is on it or the drag is on, and reports the drag's
/// horizontal offset from where the drag began; the board turns that into widths. It sits between columns,
/// never over a card, so a card drag and a card click do not reach it. It shows a line while the pointer is
/// on it or the drag is on.
struct BoardColumnResizeHandle: View {
    /// The drag's horizontal offset so far, in points, positive to the right.
    let onDragChange: (CGFloat) -> Void
    let onDragEnd: (CGFloat) -> Void

    @State private var hovering = false
    @State private var dragging = false
    /// True while this view has pushed the resize cursor and not popped it, so the pushes and pops stay paired.
    @State private var cursorPushed = false

    var body: some View {
        Rectangle()
            .boardResizeArea(isActive: hovering || dragging)
            .onHover { inside in
                hovering = inside
                updateCursor()
            }
            // Global space: the handle moves with the column it resizes, so a local translation would drift.
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { value in
                        dragging = true
                        updateCursor()
                        onDragChange(value.translation.width)
                    }
                    .onEnded { value in
                        dragging = false
                        updateCursor()
                        onDragEnd(value.translation.width)
                    }
            )
            .onDisappear { setCursor(pushed: false) }
    }

    private func updateCursor() {
        setCursor(pushed: hovering || dragging)
    }

    private func setCursor(pushed: Bool) {
        guard pushed != cursorPushed else { return }
        cursorPushed = pushed
        if pushed {
            NSCursor.resizeLeftRight.push()
        } else {
            NSCursor.pop()
        }
    }
}
