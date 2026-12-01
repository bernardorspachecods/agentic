import AppKit
import SwiftUI

struct BoardColumnResizeHandle: View {
    let onDragChange: (CGFloat) -> Void
    let onDragEnd: (CGFloat) -> Void

    @State private var hovering = false
    @State private var dragging = false
    @State private var cursorPushed = false

    var body: some View {
        Rectangle()
            .boardResizeArea(isActive: hovering || dragging)
            .onHover { inside in
                hovering = inside
                updateCursor()
            }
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
